import AppKit
let text="请听原声 "+String(repeating:"0",count:32)
func check(initial:String?="",direct:String?,paste:String?=text,expected:Issue?=nil,attempts:Int=0){
    var field=initial,tries=0
    do {
        try deliverReference(text,read:{field},direct:{field=direct},paste:{tries+=1;field=paste},wait:{})
        precondition(expected==nil && field==text)
    }catch{precondition((error as? Issue)==expected)}
    precondition(tries==attempts)
}
check(direct:text)
check(direct:"",attempts:1)
check(direct:"",paste:"",expected:.typing,attempts:1)
check(direct:"abc",expected:.partial)
check(direct:nil,expected:.unreadable)
check(initial:"Draft",direct:"",expected:.draft)
check(direct:"",paste:"wrong",expected:.partial,attempts:1)
let board=NSPasteboard.withUniqueName()
defer{board.releaseGlobally()}
board.setString("original",forType:.string)
let a=PasteLease(text,on:board)!
precondition(board.string(forType:.string)==text)
a.restore()
precondition(board.string(forType:.string)=="original")
let b=PasteLease(text,on:board)!
board.clearContents();board.setString("user copy",forType:.string)
b.restore()
precondition(board.string(forType:.string)=="user copy")
print("PASS · 7 composer simulations, clipboard restore and concurrent copy on an isolated pasteboard")

// Replay a cold start with the empty window shell observed on macOS.
var requests=[String]()
ComposerAccess.request(enhanced:true){requests.append($0);return .success}
precondition(requests.isEmpty)
ComposerAccess.request(enhanced:false){requests.append($0);return .success}
precondition(requests==["AXManualAccessibility"])
requests=[]
ComposerAccess.request(enhanced:false){key in
    requests.append(key)
    return key=="AXManualAccessibility" ? .attributeUnsupported : .notImplemented
}
precondition(requests==["AXManualAccessibility","AXEnhancedUserInterface"])
func retry(_ attempt:Int,_ elapsed:Double,_ visited:Int=10,web:Bool=false,fields:Int=0,
           matches:Int=0,overlay:Bool=false)->Double? {
    ComposerAccess.retryDelay(attempt:attempt,elapsed:elapsed,visited:visited,hasWebArea:web,
                              fields:fields,matches:matches,overlay:overlay)
}
var waitTime=0.0, retries=0
while let pause=retry(retries,waitTime) {
    precondition(pause>0 && retries<30)
    waitTime+=pause;retries+=1
}
precondition(waitTime>=3.5 && waitTime<=3.61)
precondition(retry(12,2.3,1678,web:true,fields:1,matches:1)==nil)
precondition(retry(2,0.27,10,web:true)==nil && retry(2,0.27,40)==nil)
precondition(retry(2,0.27,10,fields:1)==nil && retry(0,0,3000)==nil)
precondition(retry(0,0,overlay:true)==nil && retry(0,0,matches:2)==nil)
print("PASS · Codex AX startup, compatibility fallback, 10-node shell, bounded retries and stop conditions")

func recognizes(_ labels:[String],_ tools:[String]=[],rich:Bool=false,lower:Bool=true,disabled:Bool=false) ->Bool {
    ComposerMatcher.looksLikeChat(labels:labels,role:"AXTextArea",editor:rich,lower:lower,controls:tools,rejected:disabled)
}
precondition(recognizes(["和 Codex 一起工作"]))
precondition(recognizes(["编辑文字","Work with Codex"]))
precondition(recognizes([""],["听写","完全访问"]))
precondition(recognizes([],["Add files","Dictate"]))
precondition(recognizes([],["听写"],rich:true))
precondition(!recognizes(["搜索 Codex"]))
precondition(!recognizes(["Search","Ask Codex"]))
precondition(!recognizes([""],["听写"]))
precondition(!recognizes([],["听写","完全访问"],lower:false))
precondition(!recognizes(["和 Codex 一起工作"],disabled:true))
precondition(!recognizes(["自行撰写回复"],["听写","模型"]))
precondition(!recognizes([""],["添加文件","发送消息"]))
precondition(!recognizes([""]))
for (count,menu,expected) in [(0,false,Issue.editor),(2,false,.ambiguous),(1,true,.overlay)] {
    do {try ComposerMatcher.pick(count:count,overlay:menu);preconditionFailure()}
    catch {precondition((error as? Issue)==expected && expected.allowsLocalCapture && expected.allowsRecovery)}
}
try ComposerMatcher.pick(count:1,overlay:false)
precondition(!Issue.changed.allowsRecovery && !Issue.target.allowsLocalCapture && !Issue.draft.allowsLocalCapture)
precondition(Issue.focus.allowsRecovery)
let ctrl=VoiceShortcut.controlSpace
precondition(ctrl.choose{_ in true} == .controlSpace)
precondition(ctrl.choose{$0 != .controlSpace} == .optionSpace)
precondition(ctrl.choose{_ in false} == nil)
precondition(VoiceShortcut.legacy.choose{_ in true} == .legacy)
precondition(ctrl.keys.count==2 && VoiceShortcut.optionSpace.keys.count==2)
print("PASS · composer labels, unlabelled editor controls, menus, drafts, ambiguity and fallback shortcuts")
precondition(RecordingSource.afterMouseUp(duration:0.15,dragged:false) == .buttonTap)
precondition(RecordingSource.afterMouseUp(duration:0.6,dragged:false) == .buttonHold)
precondition(RecordingSource.afterMouseUp(duration:0.12,dragged:true)==nil)
precondition(RecordingSource.afterMouseUp(duration:0.6,dragged:true)==nil)
precondition(RecordingSource.buttonHold.releaseEndsRecording && !RecordingSource.buttonTap.releaseEndsRecording)
var pause=SpeechPause()
for _ in 0..<8 {pause.frame(0.0001)}
for _ in 0..<20 {pause.frame(0.04)}
for _ in 0..<95 {pause.frame(0.0001)}
precondition(pause.decision == .listen)
for _ in 0..<12 {pause.frame(0.08)}
for _ in 0..<99 {pause.frame(0.0001)}
precondition(pause.decision == .listen)
pause.frame(0)
precondition(pause.decision == .finish)
var silent=SpeechPause()
silent.frame(0.9)
for _ in 0..<499 {silent.frame(0.00012)}
precondition(silent.decision == .discard)
var pcmPause=SpeechPause()
for _ in 0..<24000 {pcmPause.sample(1800)}
for _ in 0..<48000 {pcmPause.sample(0)}
precondition(pcmPause.decision == .finish)
print("PASS · tap, hold, drag, draft-only delivery, interrupted speech, silence and brief noise")

// The input is available immediately after release, before the earlier
// delivery completes. Its stale completion cannot hide the second meter.
var sequence=TakeSequence()
let first=sequence.begin()!
precondition(sequence.begin()==nil)
sequence.stop();sequence.enqueue()
let second=sequence.begin()!
precondition(sequence.delivering && sequence.recording)
precondition(!sequence.complete(first))
precondition(sequence.recording && !sequence.delivering)
sequence.stop();sequence.enqueue()
let third=sequence.begin()!
sequence.stop();sequence.enqueue()
precondition(!sequence.complete(second) && sequence.delivering)
precondition(sequence.complete(third) && !sequence.delivering)
precondition(!sequence.complete(third))
let fourth=sequence.begin()!
sequence.stop();sequence.enqueue()
_ = sequence.begin()
sequence.stop()
precondition(!sequence.complete(fourth) && !sequence.recording && !sequence.delivering)

// Block the first writer and prove a second and third lookup can complete.
// A cancelled lookup must never be reused by a subsequent take.
let lane=TakePipeline<Int>()
let allow=DispatchSemaphore(value:0), entered=DispatchSemaphore(value:0)
let located=DispatchSemaphore(value:0), drained=DispatchSemaphore(value:0)
var delivered=[Int]()
lane.prepare(1,locate:{1},failed:{_ in preconditionFailure()})
lane.deliver(1){ result in
    entered.signal()
    precondition(allow.wait(timeout:.now()+3) == .success)
    delivered.append(try! result!.get())
}
precondition(entered.wait(timeout:.now()+2) == .success)
lane.prepare(2,locate:{2},failed:{_ in preconditionFailure()})
lane.deliver(2){ result in delivered.append(try! result!.get()) }
lane.prepare(3,locate:{3},failed:{_ in preconditionFailure()})
lane.discard(3)
lane.prepare(4,locate:{located.signal();return 4},failed:{_ in preconditionFailure()})
lane.deliver(4){ result in delivered.append(try! result!.get());drained.signal() }
precondition(located.wait(timeout:.now()+2) == .success)
allow.signal()
precondition(drained.wait(timeout:.now()+2) == .success)
precondition(delivered==[1,2,4])
print("PASS · concurrent recording, delayed delivery, FIFO, cancellation and stale HUD completion")

// Measured in Codex: the sole, empty .placeholder paragraph is a single
// line feed both in AXValue and AXStringForRange, even when not focused.
func readEditor(_ raw:String?,_ ranged:String?,_ count:Int?,_ shape:ComposerParagraph)->String?{
    ComposerParagraph.resolve(raw:raw,range:ranged,count:count,paragraph:shape)
}
let blank=readEditor("\n","\n",1,.placeholder)
precondition(blank=="")
precondition(readEditor("\n",nil,1,.placeholder)=="")
precondition(readEditor(nil,"\n",1,.placeholder)=="")
precondition(readEditor("\r\n","\r\n",2,.placeholder)=="")
precondition(readEditor(nil,nil,0,.placeholder)==nil)
precondition(readEditor("",nil,3,.unknown)==nil)
precondition(readEditor("","文字",2,.unknown)=="文字")
precondition(readEditor("\n","有文字",3,.placeholder)==nil)
precondition(readEditor("\n","\n",2,.placeholder)=="\n")
precondition(readEditor("\n","\n",1,.unknown)=="\n")
for draft in [" ","\t","\n\n","\n "," \n","草稿\n","\n草稿","原声编号  ","\u{00a0}"] {
    for state in [ComposerParagraph.unknown,.placeholder] {
        precondition(readEditor(draft,draft,draft.utf16.count,state)==draft)
    }
}
precondition(readEditor(text+"\n",text,text.utf16.count,.singleText(text))==text)
precondition(readEditor(text+"\n",text,text.utf16.count,.unknown)==nil)
precondition(readEditor(text+"\n",text+"\n",text.utf16.count+1,.unknown)==text+"\n")
precondition(readEditor(text+"\n\n",text+"\n\n",text.utf16.count+2,.singleText(text))==text+"\n\n")
precondition(readEditor(text+" \n",text+" \n",text.utf16.count+2,.singleText(text))==text+" \n")

final class SimulatedEditor:DeliveryEditor {
    static var current=SimulatedEditor()
    static func locate(diagnostic:Bool)throws->SimulatedEditor {current}
    var value:String?=""
    var staleOnce=false
    var pastes=0
    var acceptsAX=true
    func sameEditor(as other:SimulatedEditor)->Bool{self === other}
    func valid()->Bool {self === Self.current}
    func insert(_ edit:VoiceDraft.Edit)throws{
        if staleOnce {staleOnce=false;value=(value ?? "")+"刚输入";throw Issue.draft}
        try deliverReference(edit.addition,after:edit.base,read:{value},direct:{
            if self.acceptsAX {self.value=edit.result}
        },paste:{self.pastes+=1;self.value=edit.result},wait:{})
    }
}
let editor=SimulatedEditor.current
let writer=ComposerWriter<SimulatedEditor>()
let notes=Inbox(test:true)
let refs=(0..<10).map{_ in notes.add(wave(Data(count:12000)))!}
let early=try TakeTarget<SimulatedEditor>.locate()
func append(_ id:String,_ error:Issue?=nil) {
    do{_=try writer.deliver(id,to:early,available:notes.available);precondition(error==nil)}
    catch let issue as Issue{precondition(issue==error)}
    catch{preconditionFailure()}
}
for base in ["","已有文字🙂","编辑过的原声 请听原声 "+String(repeating:"a",count:32),"多行\n下一行\n"," \t","👩🏽‍💻e\u{301}","a\u{00a0}",String(repeating:"文",count:2400)] {
    editor.value=base
    var expected=base
    editor.pastes=0
    for (index,id) in refs.enumerated(){
        editor.acceptsAX=index%2==0
        append(id)
        expected+=(expected.isEmpty || expected.last?.isWhitespace==true ? "" : " ")+"请听原声 "+id
        precondition(editor.value==expected)
        append(id) // retry can't duplicate the reference
        precondition(editor.value==expected)
        if index==3 {expected+=" 补几个字";editor.value=expected}
    }
    precondition(editor.pastes==5)
    editor.value="" // user submits outside the writer
    append(refs[0])
    precondition(editor.value=="请听原声 "+refs[0])
}
editor.value="开始";editor.staleOnce=true;append(refs[1])
precondition(editor.value=="开始刚输入 请听原声 "+refs[1])
editor.value=nil;append(refs[1],.unreadable)
editor.value="保留";append(String(repeating:"f",count:32),.expired)
precondition(editor.value=="保留")
let bridge=PanelDrafts<SimulatedEditor>()
let one=try bridge.open()
precondition(bridge.pending && !bridge.freezeIfIdle())
try bridge.finish(one,writer:writer)
precondition(editor.value=="保留 请听原声 "+one)
do{try bridge.finish(one,writer:writer);preconditionFailure()}catch Issue.expired{}
bridge.release(one)
precondition(!bridge.pending && bridge.freezeIfIdle())
do{_=try bridge.open();preconditionFailure()}catch Issue.editor{}
bridge.resume()
let old=try bridge.open()
SimulatedEditor.current=SimulatedEditor()
append(refs[1],.changed)
do{try bridge.finish(old,writer:writer);preconditionFailure()}catch Issue.changed{}
precondition(SimulatedEditor.current.value=="" && editor.value=="保留 请听原声 "+one)
print("PASS · verified draft append, 8 bases × 10 takes, edits, repeat protection, AX and paste, expired ID, editor identity")
print("PASS · panel capability is one-shot and bound to the starting conversation, pending takes block updates")
