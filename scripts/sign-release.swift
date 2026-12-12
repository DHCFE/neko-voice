// Publisher tool only. No signing key is needed to install or check for updates.
import Foundation
import CryptoKit

func fail(_ message:String)->Never {FileHandle.standardError.write(Data((message+"\n").utf8));exit(1)}
let path=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Neko Voice Publisher",isDirectory:true)
let secret=path.appendingPathComponent("release.ed25519")
let args=CommandLine.arguments
if args.count==2 && args[1]=="init" {
    try FileManager.default.createDirectory(at:path,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
    let key=Curve25519.Signing.PrivateKey()
    let fd=open(secret.path,O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW,0o600)
    guard fd>=0 else{fail("Could not create signing key. Never replace an existing publisher key.")}
    let file=FileHandle(fileDescriptor:fd,closeOnDealloc:true)
    try file.write(contentsOf:key.rawRepresentation);try file.close()
    print(key.publicKey.rawRepresentation.base64EncodedString())
    exit(0)
}
let key=try Curve25519.Signing.PrivateKey(rawRepresentation:Data(contentsOf:secret))
let pub=key.publicKey.rawRepresentation.base64EncodedString()
if args.count==2 && args[1]=="public" {print(pub);exit(0)}
guard args.count==3, args[1].range(of:"^v[0-9]+[.][0-9]+[.][0-9]+$",options:.regularExpression) != nil else{
    fail("Usage: swift scripts/sign-release.swift v1.5.0 Neko-Voice-macOS.zip")
}
guard try String(contentsOfFile:"Sources/Updates.swift",encoding:.utf8).contains("\"\(pub)\"") else{fail("Wrong publisher key.")}
let file=URL(fileURLWithPath:args[2])
let data=try Data(contentsOf:file,options:.mappedIfSafe)
let message=Data("neko-voice/v1\n\(args[1])\n".utf8)+Data(SHA256.hash(data:data))
let sig=try key.signature(for:message)
try sig.write(to:file.appendingPathExtension("sig"),options:.atomic)
