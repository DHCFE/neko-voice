import Foundation
import CryptoKit

func feed(_ tag:String,_ size:Int=4,pre:Bool=false)->Data{
    Data("""
    {"tag_name":"\(tag)","draft":false,"prerelease":\(pre),"assets":[
    {"name":"Neko-Voice-macOS.zip","size":\(size)},{"name":"Neko-Voice-macOS.zip.sig","size":64}]}
    """.utf8)
}
func rejects(_ body:()throws->Void){do{try body();preconditionFailure("expected rejection")}catch{}}
for tag in ["v1.4.0","v1.5.0"]{let result=try Release.newer(feed(tag),than:"1.5.0");precondition(result==nil)}
for tag in ["v1.05.1","v1.5.1-rc","v1.6","v../","v1.8.0/other","other"]{
    rejects{_=try Release.newer(feed(tag),than:"1.5.0")}
}
rejects{_=try Release.newer(feed("v1.6.0",pre:true),than:"1.5.0")}
rejects{_=try Release.newer(feed("v1.6.0",100000000),than:"1.5.0")}
rejects{_=try Release.newer(Data(),than:"1.5.0")}
let rel=try Release.newer(feed("v1.10.0"),than:"1.9.9")!
let zip=Data([1,2,3,4])
let key=Curve25519.Signing.PrivateKey()
let pub=key.publicKey.rawRepresentation
let sig=try key.signature(for:Data("neko-voice/v1\nv1.10.0\n".utf8)+Data(SHA256.hash(data:zip)))
try rel.verify(zip,sig,publicKey:pub)
rejects{try rel.verify(Data([1,2,3,5]),sig,publicKey:pub)}
rejects{try rel.verify(zip,sig)}
rejects{try rel.verify(zip,sig.dropLast(),publicKey:pub)}
rejects{try Release.newer(feed("v1.11.0"),than:"1.5.0")!.verify(zip,sig,publicKey:pub)}
precondition(ReleaseFeed.trusted(rel.url(Release.archive)))
for u in ["http://github.com/","https://github.com.example.com/","https://github.com@wrong.com/","https://github.com:443/"]{
    precondition(!ReleaseFeed.trusted(URL(string:u)))
}
let now=Date()
precondition(UpdatePolicy.due(now:now,last:nil,enabled:true))
precondition(!UpdatePolicy.due(now:now,last:nil,enabled:false))
precondition(!UpdatePolicy.due(now:now,last:now.addingTimeInterval(-86399),enabled:true))
precondition(UpdatePolicy.due(now:now,last:now.addingTimeInterval(-86400),enabled:true))
for i in 0...7{precondition(UpdatePolicy.allowed(recording:i&1>0,writing:i&2>0,pending:i&4>0)==(i==0))}
print("PASS · versions, rollback prevention, corrupt files, wrong keys, retagging, redirects, daily schedule, all busy states")
if CommandLine.arguments.count==4 {
    let zip=try Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1]))
    let sig=try Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1]+".sig"))
    let stage=URL(fileURLWithPath:CommandLine.arguments[2])
    let release=try Release.newer(feed(CommandLine.arguments[3],zip.count),than:"1.4.1")!
    _=try release.unpack(zip,sig,in:stage)
    print("PASS · production public key, signed archive and extracted version")
}
