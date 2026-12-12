import AppKit
import Foundation
// A private, offscreen text view. The tests never locate a user window,
// access the microphone, use the system pasteboard or submit a message.
let app = NSApplication.shared
let view = NSTextView(frame:NSRect(x:0,y:0,width:460,height:360))
let prefix = "Draft · 已有文字🐱"
view.string=prefix
view.setSelectedRange(NSRange(location:2,length:3))
struct LocalText:DeliveryEditor {
    static func locate(diagnostic:Bool=false)throws -> LocalText {LocalText()}
    var value:String?{DispatchQueue.main.sync {view.string}}
    func sameEditor(as other:Self)->Bool {true}
    func valid()->Bool {true}
    func insert(_ edit:VoiceDraft.Edit)throws{
        try DispatchQueue.main.sync {
            guard view.string==edit.base else{throw Issue.draft}
            let end=NSRange(location:view.string.utf16.count,length:0)
            view.setSelectedRange(end)
            try deliverReference(edit.addition,after:edit.base,read:{view.string},direct:{
                view.insertText(edit.addition,replacementRange:end)
            },paste:{throw Issue.typing},wait:{})
            guard view.string==edit.result else{throw Issue.partial}
        }
    }
}
final class ResultBox {var ok=false}
let inbox=Inbox(test:true)
let panelDrafts=PanelDrafts<LocalText>()
let writer=ComposerWriter<LocalText>()
let pipeline=TakePipeline<TakeTarget<LocalText>>()
inbox.panelPending={panelDrafts.pending}
inbox.panel={ op,id in
  if op=="Z" {panelDrafts.release(id);return "K"}
  if op=="B" {return (try? panelDrafts.open()) ?? "E"}
  let done=DispatchSemaphore(value:0)
  let result=ResultBox()
  pipeline.serialize {
      defer{done.signal()}
      do{try panelDrafts.finish(id,writer:writer);result.ok=true}catch{}
  }
  return done.wait(timeout:.now()+9) == .success && result.ok ? "K":"E"
}
try inbox.start()
print("ready");fflush(stdout)
func fixtureRun(){
    while let request=readLine() {
        if request.hasPrefix("native-"), let i=Int(request.dropFirst(7)), (0..<10).contains(i) {
            let completed=DispatchSemaphore(value:0)
            pipeline.prepare(i,locate:{try TakeTarget<LocalText>.locate()},failed:{_ in exit(4)})
            let length=9600+50*i
            var samples=[Int16](repeating:0,count:length)
            for j in 0..<length {
                let k:Int = (j + 13*i) % 801
                samples[j] = Int16(k-400)
            }
            guard let id=inbox.add(wave(samples.withUnsafeBytes{Data($0)})) else{exit(5)}
            pipeline.deliver(i){target in
                guard let target=target else{exit(6)}
                do{
                    _=try writer.deliver(id,to:target.get(),available:inbox.available)
                    print(id)
                    fflush(stdout)
                }catch{exit(7)}
                completed.signal()
            }
            guard completed.wait(timeout:.now()+5) == .success else{exit(8)}
            continue
        }
        DispatchQueue.main.sync {
            switch request {
            case "snapshot": print(Data(view.string.utf8).base64EncodedString())
            case "edit":
                view.insertText(" 中间补充✍️",replacementRange:NSRange(location:view.string.utf16.count,length:0))
                view.setSelectedRange(NSRange(location:0,length:5))
                print("edited")
            case "clear":
                view.string=""
                print(view.string.isEmpty && !panelDrafts.pending && !inbox.hasPending ? "clean":"pending")
            default: exit(2)
            }
            fflush(stdout)
        }
    }
    exit(0)
}
DispatchQueue.global().async {fixtureRun()}
app.run()
