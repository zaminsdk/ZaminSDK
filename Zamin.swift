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
 public func watch(_ data:[String:Any]) async throws -> [String:Any] {
  try await call("database/watch",data)
 }
 @nonobjc public func onSnapshot(_ query:[String:Any], next:@escaping ([String:Any])->Void, error:@escaping (Error)->Void) -> Task<Void,Never> {
  Task {
   var q=query, delay:UInt64=500_000_000
   while !Task.isCancelled {
    do {
     let page=try await watch(q)
     if Task.isCancelled {return}
     if page["changed"] as? Bool == true { next(page) }
     q["cursor"]=page["resume"];delay=500_000_000
    } catch let failure {
     if Task.isCancelled {return}
     error(failure)
     let e=failure as NSError
     if e.domain=="Zamin" && [400,401,403,404,422].contains(e.code){return}
     try? await Task.sleep(nanoseconds:delay);delay=min(delay*2,30_000_000_000)
    }
   }
  }
 }

 public func rows(_ data:[String:Any]) async throws -> [String:Any] {try await call("database/list",data)}
 public func uploadFile(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/upload",data)}
 public func downloadFile(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/download",data)}
 public func listFiles(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/list",data)}
 public func fileInfo(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/info",data)}
 public func createFolder(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/mkdir",data)}
 public func moveFile(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/move",data)}
 public func deleteFile(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/delete",data)}
 public func updateFileMetadata(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/metadata",data)}
 public func shareFile(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/share",data)}
 public func revokeFileLink(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/revoke-link",data)}
 public func startUpload(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/start",data)}
 public func uploadPart(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/part",data)}
 public func uploadStatus(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/status",data)}
 public func finishUpload(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/finish",data)}
 public func cancelUpload(_ data:[String:Any]) async throws -> [String:Any] {try await call("storage/cancel",data)}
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
