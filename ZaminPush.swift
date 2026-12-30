#if os(iOS)
import UIKit
import UserNotifications

@MainActor public enum ZaminPush {
    public enum Failure: Error { case config, invalidTopic, server(Int) }
    public static var onError: ((Error) -> Void)?
    private static var complete: ((String?,String?) -> Void)?
    private static var attempt = UUID()
    private static func finish(_ device:String?,_ failure:String?){
        let callback=complete
        complete=nil
        callback?(device,failure)
    }
    public static func registrationFailed(_ error:Error){
        finish(nil,"network")
        onError?(error)
    }
    public static func enable(_ done:@escaping (String?,String?)->Void){
        guard complete==nil else{done(nil,"busy");return}
        complete=done
        attempt=UUID()
        let key=attempt
        Task {
            do {
                guard try await requestPermission() else {finish(nil,"permission");return}
                try await Task.sleep(nanoseconds:30_000_000_000)
                if key==attempt {finish(nil,"network")}
            }catch Failure.config{finish(nil,"config")}
            catch{finish(nil,"network")}
        }
    }
    public static var onOpen: (([String:Any]) -> Void)?
    public static var deviceID: String? { defaults.string(forKey: prefix+"device") }
    private static let defaults = UserDefaults.standard
    private static var prefix = "app.zamin.push."
    private static var id = ""
    private static var token: String?
    private static let observer = NotificationObserver()
    private static var pending: Task<Void,Never>?
    private static func load() throws {
        guard id.isEmpty else { return }
        guard let url = Bundle.main.url(forResource:"ZaminService-Info", withExtension:"plist"),
              let props = try PropertyListSerialization.propertyList(from:Data(contentsOf:url),format:nil) as? [String:String],
              props["bundle_id"] == Bundle.main.bundleIdentifier, let key=props["push_id"], key.range(of:"^[0-9a-f]{32}$",options:.regularExpression) != nil else { throw Failure.config }
        id=key
        prefix += key+"."
        if defaults.string(forKey:prefix+"installation") == nil {
            let bytes=(0..<32).map { _ in UInt8.random(in:0...255) }
            defaults.set(bytes.map{String(format:"%02x",$0)}.joined(),forKey:prefix+"installation")
        }
    }
    public static func initialize() {
        do { try load() } catch { onError?(error); return }
        let center=UNUserNotificationCenter.current()
        if center.delegate == nil { center.delegate=observer }
        if defaults.bool(forKey:prefix+"enabled") {
            Task {
                let settings=await center.notificationSettings()
                if settings.authorizationStatus == .denied { try? await disable() }
                else if defaults.bool(forKey:prefix+"enabled") { UIApplication.shared.registerForRemoteNotifications() }
            }
        } else if deviceID != nil { enqueue(leave:true) }
    }
    @discardableResult public static func requestPermission() async throws -> Bool {
        try load()
        let grant=try await UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound,.badge])
        defaults.set(grant,forKey:prefix+"enabled")
        if grant { UIApplication.shared.registerForRemoteNotifications() }
        else if deviceID != nil { try await disable() }
        return grant
    }
    public static func register(_ data:Data) {
        guard !id.isEmpty,defaults.bool(forKey:prefix+"enabled"),!data.isEmpty else { return }
        token=data.map{String(format:"%02x",$0)}.joined()
        enqueue()
    }
    private static var topics: [String] { defaults.stringArray(forKey:prefix+"topics") ?? [] }
    private static func update(_ topic:String, add:Bool) throws {
        try load()
        guard topic.range(of:"^[A-Za-z0-9_.-]{1,56}$",options:.regularExpression) != nil else {throw Failure.invalidTopic}
        var list=Set(topics)
        if add {list.insert(topic)} else {list.remove(topic)}
        guard list.count<=32 else {throw Failure.invalidTopic}
        defaults.set(list.sorted(),forKey:prefix+"topics")
        if token != nil {enqueue()}
    }
    public static func subscribe(_ topic:String) throws {try update(topic,add:true)}
    public static func unsubscribe(_ topic:String) throws {try update(topic,add:false)}
    public static func disable() async throws {
        try load()
        defaults.set(false,forKey:prefix+"enabled")
        token=nil
        await pending?.value
        try await sync(leave:true)
    }
    private static func enqueue(leave:Bool=false) {
        let previous=pending
        pending=Task {
            await previous?.value
            do {try await sync(leave:leave)} catch {if !leave{finish(nil,"network")};onError?(error)}
        }
    }
    private static func sync(leave:Bool) async throws {
        guard let installation=defaults.string(forKey:prefix+"installation") else {throw Failure.config}
        var payload:[String:Any]=["push_id":id,"installation":installation]
        if !leave {
            guard let token else {return}
            payload["token"]=token
            payload["topics"]=topics
        }
        var req=URLRequest(url:URL(string:"https://api.zamin.app/v1/push/"+(leave ? "leave":"install"))!)
        req.httpMethod="POST"
        req.timeoutInterval=12
        req.setValue("application/json",forHTTPHeaderField:"Content-Type")
        req.httpBody=try JSONSerialization.data(withJSONObject:payload)
        let (data,response)=try await URLSession.shared.data(for:req)
        let status=(response as? HTTPURLResponse)?.statusCode ?? 0
        guard status==200 else {throw Failure.server(status)}
        let results=try JSONDecoder().decode(Reply.self,from:data)
        defaults.set(results.device_id,forKey:prefix+"device")
        if !leave {finish(results.device_id,results.device_id==nil ? "network":nil)}
    }
    private struct Reply:Decodable {let device_id:String?}
    public static func received(_ notification:UNNotification,opened:Bool) {
        guard let msg=notification.request.content.userInfo["zamin"] as? [String:Any], let receipt=msg["receipt"] as? String,
              receipt.utf8.count==48,receipt.allSatisfy({$0.isHexDigit}) else {return}
        if opened {onOpen?(msg)}
        Task {
            var request=URLRequest(url:URL(string:"https://api.zamin.app/v1/push/receipt")!)
            request.httpMethod="POST"
            request.setValue("application/x-www-form-urlencoded",forHTTPHeaderField:"Content-Type")
            request.httpBody=Data(("receipt="+receipt+"&event="+(opened ? "opened":"delivered")).utf8)
            _ = try? await URLSession.shared.data(for:request)
        }
    }
}
private final class NotificationObserver:NSObject,UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center:UNUserNotificationCenter, willPresent notification:UNNotification) async -> UNNotificationPresentationOptions {
        await ZaminPush.received(notification,opened:false)
        return [.banner,.list,.sound]
    }
    func userNotificationCenter(_ center:UNUserNotificationCenter,didReceive response:UNNotificationResponse) async {
        await ZaminPush.received(response.notification,opened:true)
    }
}
@MainActor open class ZaminPushDelegate:NSObject,UIApplicationDelegate {
    public override init(){super.init()}
    open func application(_ application:UIApplication,didFinishLaunchingWithOptions options:[UIApplication.LaunchOptionsKey:Any]?=nil) -> Bool {
        ZaminPush.initialize()
        return true
    }
    open func application(_ application:UIApplication,didRegisterForRemoteNotificationsWithDeviceToken token:Data){ZaminPush.register(token)}
    open func application(_ application:UIApplication,didFailToRegisterForRemoteNotificationsWithError error:Error){ZaminPush.registrationFailed(error)}
}

@MainActor @objc public final class ZaminNativePush:NSObject {
    @objc public static func start(){ ZaminPush.initialize() }
    @objc public static func registerToken(_ data:Data){ ZaminPush.register(data) }
    @objc public static func failed(_ error:NSError){ ZaminPush.registrationFailed(error) }
    @objc public static func perform(_ op:String, completion:@escaping (String)->Void){
        if op=="enable" {
            ZaminPush.enable {id,error in completion(id ?? error ?? "network")}
        } else if op=="leave" {
            Task {
                do {try await ZaminPush.disable();completion("ok")}
                catch ZaminPush.Failure.config{completion("ok")}
                catch{completion("network")}
            }
        } else {completion("config")}
    }
}
#endif
