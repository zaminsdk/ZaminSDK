import Foundation
@objcMembers public final class Zamin: NSObject {
 private let appId: String
 public init(appId:String){ self.appId=appId; super.init() }
 private func call(_ path:String,_ data:[String:Any]) async throws -> [String:Any] {
  guard appId.range(of:"^[a-f0-9]{32}$",options:.regularExpression) != nil,
    let url=URL(string:"https://api.zamin.app/v1/sdk/\(path)?appId=\(appId)") else {throw URLError(.badURL)}
  var r=URLRequest(url:url,timeoutInterval:30)
  r.httpMethod="POST";r.setValue("application/json",forHTTPHeaderField:"Content-Type")
  r.httpBody=try JSONSerialization.data(withJSONObject:data)
  let (bytes,resp)=try await URLSession.shared.data(for:r)
  let payload=try JSONSerialization.jsonObject(with:bytes) as? [String:Any] ?? [:]
  guard let response=resp as? HTTPURLResponse, response.statusCode<300 else{
   throw NSError(domain:"Zamin",code:(resp as? HTTPURLResponse)?.statusCode ?? 0,userInfo:[NSLocalizedDescriptionKey:payload["error"] as? String ?? "failed"])
  }
  return payload
 }
 public func signIn(email:String,password:String) async throws -> [String:Any] {
  try await login(["email":email,"password":password])
 }
 public func register(_ data:[String:Any]) async throws -> [String:Any] {try await call("auth/register",data)}
 public func login(_ data:[String:Any]) async throws -> [String:Any] {try await call("auth/login",data)}
 public func verifyEmail(_ data:[String:Any]) async throws -> [String:Any] {try await call("auth/verify-email",data)}
 public func session(_ data:[String:Any]) async throws -> [String:Any] {try await call("auth/session",data)}
 public func logout(_ data:[String:Any]) async throws -> [String:Any] {try await call("auth/logout",data)}
 public func rows(_ data:[String:Any]) async throws -> [String:Any] {try await call("database/list",data)}
 public func insert(_ data:[String:Any]) async throws -> [String:Any] {try await call("database/insert",data)}
 public func update(_ data:[String:Any]) async throws -> [String:Any] {try await call("database/update",data)}
 public func remove(_ data:[String:Any]) async throws -> [String:Any] {try await call("database/delete",data)}
 public func startId(_ data:[String:Any]) async throws -> [String:Any] {try await call("id/start",data)}
 public func finishId(_ data:[String:Any]) async throws -> [String:Any] {try await call("id/finish",data)}
 public func idSession(_ data:[String:Any]) async throws -> [String:Any] {try await call("id/session",data)}
 public func idLogout(_ data:[String:Any]) async throws -> [String:Any] {try await call("id/logout",data)}
 public func subscribe(_ data:[String:Any]) async throws -> [String:Any] {try await call("push/subscribe",data)}
 public func poll(_ data:[String:Any]) async throws -> [String:Any] {try await call("push/poll",data)}
 public func unsubscribe(_ data:[String:Any]) async throws -> [String:Any] {try await call("push/unsubscribe",data)}
}
