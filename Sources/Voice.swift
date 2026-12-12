import Foundation
import AVFoundation
import Darwin

// Every note and its independent receipt live in the helper, never on disk.
// R + id + byte index reads one chunk. A + id + receipt completes the transfer.
// No dependency on a particular Codex thread or MCP server process.
final class Inbox {
    private let queue = DispatchQueue(label: "local.neko.inbox")
    private struct Entry {
        let created: TimeInterval
        let data: Data
        let receipt: String
    }
    private var entries: [String:Entry] = [:]
    private var health = (mic:false, ax:false, busy:false, shortcut:"", registered:false, conflict:false, floating:false, style:"green")
    func report(mic:Bool, ax:Bool, busy:Bool, shortcut:String="", registered:Bool=false, conflict:Bool=false, floating:Bool=false, style:String="green") {
        queue.async { self.health = (mic, ax, busy, shortcut, registered, conflict, floating, style) }
    }
    private let lifetime: TimeInterval
    private let chunkBytes=4*48000
    private func key() -> String { UUID().uuidString.replacingOccurrences(of:"-",with:"").lowercased() }
    private let fd = socket(AF_UNIX, SOCK_STREAM, 0)
    private let path: String
    init(test:Bool=false, lifetime:TimeInterval=600){
        self.lifetime = test ? lifetime : 600
        path = "/tmp/neko-voice-\(getuid())" + (test ? "-test" : "") + "/voice.sock"
    }
    private var source: DispatchSourceRead?
    func start() throws {
        func check(_ ok:Bool) throws { if !ok {throw NSError(domain:NSPOSIXErrorDomain,code:Int(errno))} }
        let dir = (path as NSString).deletingLastPathComponent
        try check(mkdir(dir,0o700)==0 || errno==EEXIST)
        var st = stat()
        try check(lstat(dir,&st)==0 && st.st_uid==getuid() && (st.st_mode & S_IFMT)==S_IFDIR && st.st_mode & 0o077 == 0)
        var addr = sockaddr_un()
        addr.sun_family=sa_family_t(AF_UNIX)
        let len = socklen_t(MemoryLayout<sockaddr_un>.size)
        addr.sun_len=UInt8(len)
        withUnsafeMutableBytes(of:&addr.sun_path){$0.copyBytes(from:path.utf8CString.map{UInt8(bitPattern:$0)})}
        try withUnsafePointer(to:&addr){ p in try p.withMemoryRebound(to:sockaddr.self,capacity:1){ a in
            if Darwin.bind(fd,a,len) != 0 {
                try check(errno==EADDRINUSE)
                let probe = socket(AF_UNIX,SOCK_STREAM,0)
                defer { close(probe) }
                try check(connect(probe,a,len) != 0 && errno==ECONNREFUSED)
                try check(unlink(path)==0 && Darwin.bind(fd,a,len)==0)
            }
        }}
        try check(chmod(path,0o600)==0 && listen(fd,8)==0)
        let s = DispatchSource.makeReadSource(fileDescriptor:fd,queue:queue)
        s.setEventHandler{ [weak self] in self?.serve() }
        s.resume();source=s
    }
    var panel:((String,String)->String)?
    var panelPending:()->Bool = {false}
    var hasPending:Bool {queue.sync{!entries.isEmpty}}
    var hasRoom:Bool {queue.sync{entries.count<10}}
    func add(_ data:Data) -> String? {
        let id=key()
        return queue.sync {
            guard entries.count<10 else{return nil}
            entries[id]=Entry(created:Date.timeIntervalSinceReferenceDate,data:data,receipt:key())
            queue.asyncAfter(deadline:.now()+lifetime){ [weak self] in self?.entries.removeValue(forKey:id) }
            return id
        }
    }
    private func lookup(_ id:String) -> Entry? {
        guard let e=entries[id],Date.timeIntervalSinceReferenceDate-e.created<lifetime else{return nil}
        return e
    }
    func available(_ id:String)->Bool{queue.sync{lookup(id) != nil}}
    func forget(_ id:String){queue.async{self.entries.removeValue(forKey:id)}}

    // A disconnected or partial reader must not consume a recording.
    private func response(_ client:Int32) -> Data? {
        func read(_ n:Int)->[UInt8]? {
            var buf=[UInt8](repeating:0,count:n)
            return recv(client,&buf,n,MSG_WAITALL)==n ? buf : nil
        }
        func field(_ n:Int)->String? {
            guard let bytes=read(n) else{return nil}
            return String(bytes:bytes,encoding:.ascii)
        }
        func bytes(_ s:String)->Data{Data(s.utf8)}
        guard let command=field(1) else{return nil}
        switch command {
        case "B","J","Z":
            let id=command=="B" ? "" : field(32)
            guard let id=id,id.allSatisfy({$0.isHexDigit}) else{return nil}
            return bytes(panel?(command,id) ?? "E")
        case "P":
            return queue.sync {
                let snapshot:[String:Any]=["protocol":2,"mic":health.mic,"ax":health.ax,
                    "busy":health.busy,"pending":!entries.isEmpty || panelPending(),"buttonDraftOnly":true,"draftOnly":true,
                    "shortcut":health.shortcut, "registered":health.registered,"conflict":health.conflict,"floating":health.floating,"style":health.style]
                return try? JSONSerialization.data(withJSONObject:snapshot)
            }
        case "R":
            guard let id=field(32),let index=read(1)?.first else{return nil}
            guard let note=queue.sync(execute:{lookup(id)}) else{return bytes("E")}
            let start=44+Int(index)*chunkBytes
            guard start<note.data.count else{return bytes("I")}
            let end=min(start+chunkBytes,note.data.count)
            var packet=bytes(end==note.data.count ? "D"+note.receipt : "M")
            packet.append(wave(note.data.subdata(in:start..<end)))
            return packet
        case "A":
            guard let id=field(32),let token=field(32) else{return nil}
            return queue.sync {
                guard let note=lookup(id),note.receipt==token else{return bytes("E")}
                entries.removeValue(forKey:id)
                return bytes("K")
            }
        default:
            // Compatibility for 6.0 clients which send just the original 32 hex digits.
            guard command.first?.isHexDigit==true,let tail=field(31) else{return nil}
            let id=command+tail
            return queue.sync {
                guard let entry=lookup(id) else{return nil}
                entries.removeValue(forKey:id)
                return entry.data
            }
        }
    }
    private func serve(){
        let client=accept(fd,nil,nil)
        guard client>=0 else{return}
        DispatchQueue.global().async {
            defer{close(client)}
            var uid:uid_t=0,gid:gid_t=0
            guard getpeereid(client,&uid,&gid)==0,uid==getuid() else{return}
            var flag:Int32=1, timeout=timeval(tv_sec:3,tv_usec:0)
            setsockopt(client,SOL_SOCKET,SO_NOSIGPIPE,&flag,4)
            for key in [SO_RCVTIMEO,SO_SNDTIMEO] { setsockopt(client,SOL_SOCKET,key,&timeout,socklen_t(MemoryLayout<timeval>.size)) }
            guard let packet=self.response(client) else{return}
            packet.withUnsafeBytes{ raw in
                var off=0
                while off<raw.count {
                    let n=send(client,raw.baseAddress!.advanced(by:off),raw.count-off,0)
                    if n<=0{return};off+=n
                }
            }
        }
    }
}

func wave(_ pcm:Data)->Data {
    var data=Data()
    func tag(_ s:String){data.append(contentsOf:s.utf8)}
    func num(_ x:Int,_ count:Int=4){for i in 0..<count{data.append(UInt8(truncatingIfNeeded:x>>(8*i)))}}
    tag("RIFF");num(36+pcm.count);tag("WAVEfmt ");num(16);num(1,2);num(1,2);num(24000);num(48000);num(2,2);num(16,2);tag("data");num(pcm.count);data.append(pcm)
    return data
}

final class Capture {
    private let engine=AVAudioEngine()
    private let lock=NSLock()
    private var pcm=Data(), peak:Float=0, level:Float=0
    private var tapped=false
    private var speech=SpeechPause()
    func start() throws {
        let node=engine.inputNode,format=node.outputFormat(forBus:0)
        guard format.sampleRate>0,format.channelCount>0,
              let output=AVAudioFormat(commonFormat:.pcmFormatInt16,sampleRate:24000,channels:1,interleaved:false),
              let converter=AVAudioConverter(from:format,to:output) else{throw NSError(domain:"Input",code:1)}
        node.installTap(onBus:0,bufferSize:1024,format:format){ [weak self] buffer,_ in
            guard let self=self,let dst=AVAudioPCMBuffer(pcmFormat:output,frameCapacity:AVAudioFrameCount(ceil(Double(buffer.frameLength)*24000/format.sampleRate))+128) else{return}
            var used=false
            let status=converter.convert(to:dst,error:nil){ _,state in
                if used {state.pointee = .noDataNow;return nil}
                used=true;state.pointee = .haveData;return buffer
            }
            guard status != .error,let ptr=dst.int16ChannelData?[0] else{return}
            self.lock.lock();defer{self.lock.unlock()}
            let n=min(Int(dst.frameLength),(5760000-self.pcm.count)/2)
            var vol:Float=0
            for i in 0..<n {vol=max(vol,abs(Float(ptr[i]))/32768); self.speech.sample(ptr[i])}
            self.peak=max(self.peak,vol);self.level=max(vol,self.level*0.78)
            self.pcm.append(UnsafeRawPointer(ptr).assumingMemoryBound(to:UInt8.self),count:n*2)
        }
        tapped=true;engine.prepare();try engine.start()
    }
    func meter()->(Float,Double,SpeechPause.Action){lock.lock();defer{lock.unlock()};return(level,Double(pcm.count)/48000,speech.decision)}
    func stop()->Data?{
        if tapped {engine.inputNode.removeTap(onBus:0);tapped=false}
        engine.stop()
        lock.lock();defer{lock.unlock()}
        guard pcm.count>=12000,peak>0.001 else{return nil}
        return wave(pcm)
    }
}
