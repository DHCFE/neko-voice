import Foundation

enum FloatingStyle:String, CaseIterable {
    case green, cat
    var title:String { self == .green ? "绿色麦克风" : "小猫录音机" }
    var action:String { self == .green ? "只填入，自己发" : "录完自动发" }
}

enum RecordingSource {
    case shortcut, buttonHold, buttonTap, pet
    var sendsAutomatically:Bool { self == .shortcut || self == .pet }
    func delivery(_ style:FloatingStyle)->Self {
        self != .shortcut && style == .cat ? .pet:self
    }
    var releaseEndsRecording:Bool { self == .buttonHold }

    static func afterMouseUp(duration:TimeInterval, dragged:Bool)->RecordingSource? {
        if dragged {return nil}
        return duration<0.38 ? .buttonTap : .buttonHold
    }
}

// Voice activity estimate, not speech recognition. Only used for hands-free takes.
// Use 20 ms RMS frames rather than the smoothed peak that drives the meter.
struct SpeechPause {
    enum Action {case listen, finish, discard}
    private var noise=0.0015
    private var recent=[Bool]()
    private var active=false
    private var frames=0, lastVoice=0
    private var sum=0.0, count=0
    var decision:Action {
        if active && frames-lastVoice>=100 {return .finish}
        if !active && frames>=500 {return .discard}
        return .listen
    }
    mutating func sample(_ sample:Int16) {
        let normalized=Double(sample)/32768
        sum+=normalized*normalized
        count+=1
        if count==480 {
            frame(sqrt(sum/480))
            count=0;sum=0
        }
    }
    mutating func frame(_ rms:Double){
        frames+=1
        let above=rms>max(0.0035,noise*2.6)
        if !above {noise=max(0.00035,min(0.012,noise*0.92+rms*0.08))}
        recent.append(above)
        if recent.count>20 {recent.removeFirst()}
        if !active && recent.filter({$0}).count>=9 {active=true}
        if above && active {lastVoice=frames}
    }
}

// Only microphone access is exclusive. Older deliveries can finish while a new
// take is recording. A late completion must not replace a newer meter or HUD.
struct TakeSequence {
    private(set) var serial=0
    private(set) var recording=false
    private var pending=Set<Int>()
    var delivering:Bool { !pending.isEmpty }
    mutating func begin()->Int? {
        guard !recording else{return nil}
        serial+=1
        recording=true
        return serial
    }
    mutating func stop(){recording=false}
    mutating func enqueue(){pending.insert(serial)}
    mutating func complete(_ number:Int)->Bool{
        pending.remove(number) != nil && number==serial && !recording
    }
}

// Locate on key-down. A very short take can end before that lookup finishes.
// The second serial queue preserves release order without delaying the next
// key-down lookup behind pasteboard waits or send verification.
final class TakePipeline<Target> {
    typealias Snapshot=Result<Target,Error>
    private let lookup=DispatchQueue(label:"local.neko.locate")
    private let writer=DispatchQueue(label:"local.neko.deliver")
    private var prepared:(Int,Snapshot)?

    func prepare(_ number:Int,locate:@escaping ()throws->Target,failed:@escaping (Error)->Void){
        lookup.async {
            let result=Result{try locate()}
            self.prepared=(number,result)
            if case .failure(let error)=result {DispatchQueue.main.async{failed(error)}}
        }
    }
    func discard(_ number:Int){
        lookup.async {if self.prepared?.0==number{self.prepared=nil}}
    }
    func deliver(_ number:Int,run:@escaping (Snapshot?)->Void){
        lookup.async {
            let result=self.prepared.flatMap{$0.0==number ? $0.1:nil}
            self.prepared=nil
            self.writer.async {run(result)}
        }
    }
}
