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
precondition(!RecordingSource.buttonTap.sendsAutomatically && !RecordingSource.buttonHold.sendsAutomatically)
precondition(RecordingSource.shortcut.sendsAutomatically)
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

let ids=(0..<10).map{String(repeating:String($0),count:32)}
var previous:VoiceDraft?, draftField=""
for i in 0..<10 {
    let edit=try VoiceDraft.plan(id:ids[i],source:i==0 ? .buttonHold : (i%2==0 ? .buttonTap:.shortcut),
                                 initiallyEmpty:i==0,field:draftField,previous:previous,available:{_ in true})
    precondition(!edit.autoSubmit && edit.base==draftField)
    try deliverReference(edit.addition,after:edit.base,read:{draftField},direct:{
        if i%2==0 {draftField+=edit.addition}
    },paste:{precondition(i%2==1);draftField+=edit.addition},wait:{})
    precondition(draftField==edit.draft.text && edit.draft.ids==Array(ids.prefix(i+1)))
    previous=edit.draft
}
for source in [RecordingSource.shortcut,.buttonTap,.buttonHold]{
    for empty in [true,false] {
        let edit=try VoiceDraft.plan(id:ids[1],source:source,initiallyEmpty:empty,field:"",previous:nil,available:{_ in true})
        precondition(edit.autoSubmit==(source == .shortcut && empty))
    }
}
let original=VoiceDraft(ids:[ids[0]])
for value:String? in [nil,"draft",original.text+" "," "+original.text,original.text+" 我的补充",text+" "+text] {
    do {_=try VoiceDraft.plan(id:ids[1],source:.shortcut,initiallyEmpty:true,field:value,previous:original,available:{_ in true});preconditionFailure()}
    catch{precondition(error as? Issue == (value==nil ? .unreadable:.draft))}
}
for test in 0...2 {
    do {
        _=try VoiceDraft.plan(id:ids[1],source:.shortcut,initiallyEmpty:true,field:original.text,
                              previous:test==0 ? nil:original,available:{test==0 || $0 != ids[test-1]})
        preconditionFailure()
    } catch{precondition(error as? Issue == (test==2 ? .expired:.draft))}
}
var fieldWhileEditing=original.text
do {
    try deliverReference(" "+text,after:original.text,read:{fieldWhileEditing},direct:{fieldWhileEditing=""},paste:{preconditionFailure()},wait:{})
    preconditionFailure()
} catch {precondition(error as? Issue == .draft)}
print("PASS · 10 successive draft appends, no mixed-mode auto-send, direct/paste fallback, edits and expiration")

// Exercise the production writer with the same input transitions as the
// desktop, without accessing any real editor or sending a system event.
final class SimulatedEditor:DeliveryEditor {
    static var current=SimulatedEditor()
    static func locate(diagnostic:Bool)throws->SimulatedEditor {current}
    var value:String?=""
    let thread:UUID
    init(_ thread:UUID=UUID()){self.thread=thread}
    func sameConversation(as other:SimulatedEditor)->Bool {thread==other.thread}
    var messages=[String]()
    var canSend=true
    var interrupted=false
    var duringSend:()->Void={}
    func sameEditor(as other:SimulatedEditor)->Bool {self === other}
    func valid()->Bool {self === Self.current}
    func insert(_ edit:VoiceDraft.Edit)throws{
        guard value==edit.base else{throw Issue.draft}
        value=edit.base+edit.addition
    }
    func send(_ text:String)throws{
        guard value==text else{throw Issue.submit}
        guard canSend else{throw Issue.manual}
        if interrupted {throw Issue.submit}
        duringSend()
        messages.append(text);value=""
    }
}
let editor=SimulatedEditor.current, writer=ComposerWriter<SimulatedEditor>()
let notes=Inbox(test:true)
let refs=(0..<10).map{_ in notes.add(wave(Data(count:12000)))!}
typealias Target=TakeTarget<SimulatedEditor>
func writeTake(_ index:Int,_ source:RecordingSource,_ t:Target?=nil,expect:Issue?=nil){
    do {
        _=try writer.deliver(refs[index],to:t ?? Target.locate(),source:source,inbox:notes)
        precondition(expect==nil)
    }catch{precondition((error as? Issue)==expect && expect != nil)}
}
var next:Target?
editor.duringSend={next=try! Target.locate()}
writeTake(0,.shortcut)
editor.duringSend={}
writeTake(1,.shortcut,next)
precondition(editor.messages==refs.prefix(2).map{"请听原声 "+$0})
let early=try Target.locate()
writeTake(2,.buttonHold)
writeTake(3,.buttonTap,early)
writeTake(4,.shortcut)
precondition(editor.messages.count==2 && editor.value==VoiceDraft(ids:Array(refs[2...4])).text)
editor.value="";editor.canSend=false
writeTake(5,.shortcut)
writeTake(6,.shortcut)
precondition(editor.messages.count==2 && editor.value==VoiceDraft(ids:Array(refs[5...6])).text)
editor.value="我的草稿"
writeTake(7,.shortcut,expect:.draft)
precondition(editor.value=="我的草稿")
editor.value="";editor.canSend=true;editor.interrupted=true
writeTake(7,.shortcut,expect:.submit)
writeTake(8,.shortcut,expect:.draft)
let abandoned=try Target.locate()
SimulatedEditor.current=SimulatedEditor()
writeTake(8,.shortcut,abandoned,expect:.changed)
precondition(SimulatedEditor.current.messages.isEmpty && editor.messages.count==2)
print("PASS · production writer on simulated composer, overlapping shortcuts, manual drafts, busy button, ambiguous send, thread switch")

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
for method in [RecordingSource.buttonTap,.buttonHold,.shortcut]{
    let first=try VoiceDraft.plan(id:ids[0],source:method,initiallyEmpty:blank=="",
                                  field:blank,previous:nil,available:{_ in true})
    precondition(first.base.isEmpty && first.autoSubmit==(method == .shortcut))
    let sent=first.draft.text
    let confirmed=readEditor(sent+"\n",sent+"\n",sent.utf16.count+1,.singleText(sent))
    var readback=blank
    try deliverReference(first.addition,after:first.base,read:{readback},direct:{},paste:{readback=confirmed},wait:{})
    precondition(readback==sent)
    let next=try VoiceDraft.plan(id:ids[1],source:method,initiallyEmpty:false,
                                 field:readback,previous:first.draft,available:{_ in true})
    precondition(!next.autoSubmit && next.base==sent && next.draft.ids.count==2)
}
let sampleEditor=SimulatedEditor.current
sampleEditor.value=blank
writeTake(0,.buttonHold)
writeTake(1,.buttonTap)
precondition(sampleEditor.messages.isEmpty && sampleEditor.value==VoiceDraft(ids:Array(refs[0...1])).text)
sampleEditor.value=readEditor("\n","\n",1,.unknown)
writeTake(2,.shortcut,expect:.draft)
precondition(sampleEditor.messages.isEmpty && sampleEditor.value=="\n")
sampleEditor.value=blank
writeTake(2,.shortcut)
precondition(sampleEditor.messages==["请听原声 "+refs[2]])
print("PASS · Codex placeholder line feed, first take, paste fallback, second take, manual/shortcut separation and preserved real whitespace")

precondition(SubmitControl.accepts("排队") && SubmitControl.accepts("Queue message"))
for name in ["停止","跳过","Stop response","Remove file demo","移除附件"] {
    precondition(!SubmitControl.accepts(name) && SubmitControl.blocks(name))
}
precondition(!SubmitControl.accepts("Resend") && !SubmitControl.accepts("发送到其他应用"))
SimulatedEditor.current=SimulatedEditor()
let before=SimulatedEditor.current, after=SimulatedEditor(before.thread)
before.duringSend={next=try! Target.locate(); SimulatedEditor.current=after}
writeTake(0,.shortcut)
writeTake(1,.shortcut,next)
writeTake(2,.buttonTap)
precondition(before.messages==["请听原声 "+refs[0]] && after.messages==["请听原声 "+refs[1]] && after.value==VoiceDraft(ids:[refs[2]]).text)
writeTake(3,.buttonHold)
writeTake(4,.buttonHold)
precondition(after.messages.count==1 && after.value==VoiceDraft(ids:Array(refs[2...4])).text)
after.value=""
let stale=try Target.locate()
SimulatedEditor.current=SimulatedEditor(after.thread)
writeTake(5,.shortcut,stale,expect:.changed)
let lost=SimulatedEditor.current
lost.duringSend={SimulatedEditor.current=SimulatedEditor()}
writeTake(6,.shortcut,expect:.submit)
precondition(lost.messages.count==1 && SimulatedEditor.current.messages.isEmpty)
print("PASS · queue labels, verified editor replacement, manual desktop drafts, no blind retry or stale editor reuse")

let drafts=SimulatedEditor()
SimulatedEditor.current=drafts
for i in refs.indices {
    writeTake(i,i.isMultiple(of:2) ? .buttonTap : .buttonHold)
    precondition(drafts.messages.isEmpty && drafts.value==VoiceDraft(ids:Array(refs.prefix(i+1))).text)
}
let combined=VoiceDraft(ids:refs).text
try drafts.send(combined) // Only this simulated user click should submit the ten takes.
precondition(drafts.messages==[combined] && drafts.value=="")
writeTake(0,.buttonHold)
writeTake(1,.shortcut)
precondition(drafts.messages==[combined] && drafts.value==VoiceDraft(ids:Array(refs.prefix(2))).text)
print("PASS · ten desktop takes, one explicit send, then new draft protected from shortcut submission")
