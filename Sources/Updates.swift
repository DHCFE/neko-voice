import Foundation
import CryptoKit

enum UpdateError:String,Error {
    case connection="无法连接 GitHub，请稍后再试。"
    case release="发布信息不完整或版本号无效。"
    case signature="更新包签名不匹配，已取消安装。"
    case archive="无法解压或版本不匹配，已保留原版。"
    case pending="正在录音、填入或还有暂存原声。请在发送并取回后再更新。"
}

struct Release:Decodable {
    let tag_name:String
    let draft:Bool
    let prerelease:Bool
    struct Asset:Decodable {let name:String;let size:Int}
    let assets:[Asset]
    static let archive="Neko-Voice-macOS.zip"
    static let signature=archive+".sig"
    static let latest=URL(string:"https://api.github.com/repos/DHCFE/neko-voice/releases/latest")!
    static let key=Data(base64Encoded:"ra+FqJnIwpXp2CEHluVU6uDwdcx6RKOjPfpXwo7kni8=")!
    static func components(_ s:String)throws->[Int] {
        let parts=s.split(separator:".",omittingEmptySubsequences:false)
        guard parts.count==3 else{throw UpdateError.release}
        return try parts.map{
            guard let n=Int($0), n>=0, String(n)==$0 else{throw UpdateError.release}
            return n
        }
    }
    var version:String {String(tag_name.dropFirst())}
    static func newer(_ data:Data,than installed:String)throws->Self?{
        guard let item=try? JSONDecoder().decode(Self.self,from:data),item.tag_name.hasPrefix("v"),
              !item.draft,!item.prerelease else{throw UpdateError.release}
        guard try components(installed).lexicographicallyPrecedes(components(item.version)) else{return nil}
        for (name,limit) in [(archive,64*1024*1024),(signature,64)] {
            let matches=item.assets.filter{$0.name==name}
            guard matches.count==1,let size=matches.first?.size,(1...limit).contains(size),
                  name != signature || size==64 else{throw UpdateError.release}
        }
        return item
    }
    func url(_ name:String)->URL{
        URL(string:"https://github.com/DHCFE/neko-voice/releases/download/"+tag_name+"/"+name)!
    }
    func verify(_ data:Data,_ signature:Data,publicKey:Data=Self.key)throws{
        let message=Data("neko-voice/v1\n\(tag_name)\n".utf8)+Data(SHA256.hash(data:data))
        guard let key=try? Curve25519.Signing.PublicKey(rawRepresentation:publicKey),
              assets.first(where:{$0.name==Self.archive})?.size==data.count,
              key.isValidSignature(signature,for:message) else{throw UpdateError.signature}
    }
    func unpack(_ data:Data,_ sig:Data,in stage:URL)throws->URL{
        try verify(data,sig)
        let zip=stage.appendingPathComponent(Self.archive)
        try data.write(to:zip,options:.atomic)
        let dir=stage.appendingPathComponent("source")
        let task=Process()
        task.executableURL=URL(fileURLWithPath:"/usr/bin/ditto")
        task.arguments=["-x","-k",zip.path,dir.path]
        try task.run();task.waitUntilExit()
        let root=dir.appendingPathComponent("neko-voice")
        guard task.terminationStatus==0,
              let info=NSDictionary(contentsOf:root.appendingPathComponent("Info.plist")),
              info["CFBundleIdentifier"] as? String=="org.nekovoice.mac.helper",
              info["CFBundleShortVersionString"] as? String==version,
              ["install.command","scripts/upgrade.sh","voice-note/.codex-plugin/plugin.json"].allSatisfy({
                  FileManager.default.isReadableFile(atPath:root.appendingPathComponent($0).path)
              }) else{throw UpdateError.archive}
        return root
    }
}

// Fetch only public release metadata until the user confirms. No audio,
// clipboard, conversation data, installation id or login token is attached.
final class ReleaseFeed:NSObject,URLSessionTaskDelegate {
    private lazy var session:URLSession = {
        let config=URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies=false;config.urlCredentialStorage=nil
        config.timeoutIntervalForRequest=20;config.timeoutIntervalForResource=180
        config.httpAdditionalHeaders=["User-Agent":"Neko-Voice-Update"]
        return URLSession(configuration:config,delegate:self,delegateQueue:nil)
    }()
    static func trusted(_ url:URL?)->Bool {
        guard let u=url,u.scheme=="https",u.port==nil,u.user==nil,u.password==nil,
              let host=u.host else{return false}
        return ["github.com","api.github.com","release-assets.githubusercontent.com","objects.githubusercontent.com"].contains(host)
    }
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void){
        completionHandler(Self.trusted(request.url) ? request:nil)
    }
    func get(_ url:URL,max limit:Int)async throws->Data {
        guard Self.trusted(url) else{throw UpdateError.connection}
        let (bytes,response)=try await session.bytes(from:url)
        guard let http=response as? HTTPURLResponse,http.statusCode==200,
              Self.trusted(http.url),response.expectedContentLength<=limit else{throw UpdateError.connection}
        var data=Data()
        if response.expectedContentLength>0{data.reserveCapacity(Int(response.expectedContentLength))}
        for try await byte in bytes {
            guard data.count<limit else{throw UpdateError.release}
            data.append(byte)
        }
        return data
    }
    func check(installed:String)async throws->Release?{
        try Release.newer(await get(Release.latest,max:1024*1024),than:installed)
    }
    func prepare(_ release:Release,stage:URL)async throws->URL{
        let sig=try await get(release.url(Release.signature),max:64)
        let archive=try await get(release.url(Release.archive),max:64*1024*1024)
        return try release.unpack(archive,sig,in:stage)
    }
}

enum UpdatePolicy {
    static func due(now:Date,last:Date?,enabled:Bool)->Bool {
        guard enabled else{return false}
        guard let last=last else{return true}
        return last>now || now.timeIntervalSince(last)>=86400
    }
    static func allowed(recording:Bool,writing:Bool,pending:Bool)->Bool {
        !recording && !writing && !pending
    }
}
