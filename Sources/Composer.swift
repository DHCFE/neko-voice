import AppKit
import ApplicationServices
import Carbon

let bundleIDs:Set<String>=["com.openai.codex"]
func foreground()->NSRunningApplication? {
    guard let app=NSWorkspace.shared.frontmostApplication,bundleIDs.contains(app.bundleIdentifier ?? "") else{return nil}
    return app
}
func attr(_ e:AXUIElement,_ key:String)->CFTypeRef?{
    var value:CFTypeRef?
    guard AXUIElementCopyAttributeValue(e,key as CFString,&value) == .success else{return nil}
    return value
}
func element(_ e:AXUIElement,_ key:String)->AXUIElement?{
    guard let value=attr(e,key),CFGetTypeID(value)==AXUIElementGetTypeID() else{return nil}
    return (value as! AXUIElement)
}
func str(_ e:AXUIElement,_ key:String)->String {attr(e,key) as? String ?? ""}
func label(_ e:AXUIElement)->String{
    for k in ["AXPlaceholderValue","AXDescription","AXTitle","AXHelp"]{
        let s=str(e,k)
        if !s.isEmpty{return s}
    }
    return ""
}
// A blank ProseMirror paragraph may be exposed as one line feed. Check the
// paragraph itself before treating it as empty: whitespace can be user input.
enum ComposerParagraph:Equatable {
    case unknown
    case placeholder
    case singleText(String)

    static func inspect(_ field:AXUIElement)->Self {
        func classes(_ node:AXUIElement)->[String] {
            (attr(node,"AXDOMClassList") as? [String] ?? []).map{$0.lowercased()}
        }
        guard classes(field).contains("prosemirror"),
              let children=attr(field,"AXChildren") as? [AXUIElement],children.count==1,
              let paragraph=children.first,str(paragraph,"AXRole")=="AXGroup",
              let nodes=attr(paragraph,"AXChildren") as? [AXUIElement] else{return .unknown}
        if nodes.isEmpty {
            guard classes(paragraph).contains(where:{["placeholder","is-editor-empty"].contains($0)}),
                  str(paragraph,"AXValue").isEmpty else{return .unknown}
            return .placeholder
        }
        guard nodes.count==1,let text=nodes.first,str(text,"AXRole")=="AXStaticText",
              let value=attr(text,"AXValue") as? String,!value.isEmpty,
              !value.contains(where:{$0.isNewline}) else{return .unknown}
        return .singleText(value)
    }

    static func resolve(raw:String?,range:String?,count:Int?,
                        paragraph:@autoclosure ()->Self)->String? {
        let values=[raw,range].compactMap{$0}
        guard !values.isEmpty else{return nil}
        if values.contains(where:{$0.last?.isNewline == true}) {
            switch paragraph() {
            case .placeholder:
                // A real blank line has a break node or another paragraph.
                if let n=count,(1...2).contains(n),
                   values.allSatisfy({$0.isEmpty || $0=="\n" || $0=="\r" || $0=="\r\n"}),
                   values.contains(where:{$0.utf16.count==n}) {return ""}
            case .singleText(let line):
                // In some editors the field includes a final paragraph break
                // while the sole text node and the caret stop before it.
                if values.allSatisfy({$0==line || $0==line+"\n" || $0==line+"\r\n"}) {return line}
            case .unknown:break
            }
        }
        if let raw=raw,let range=range,!raw.isEmpty,!range.isEmpty,raw != range {return nil}
        let result=values.first(where:{!$0.isEmpty}) ?? ""
        if result.isEmpty,(count ?? 0)>0 {return nil}
        return result=="\u{200b}" ? "" : result
    }
}

enum ComposerMatcher {
    static func looksLikeChat(labels:[String], role:String, editor:Bool, lower:Bool,
                              controls:[String], rejected:Bool=false)->Bool {
        guard !rejected,role=="AXTextArea" || role=="AXTextField" else{return false}
        let hint=labels.joined(separator:" ").lowercased()
        let avoid=["search","filter","find in","rename","comment","搜索","查找","筛选","重命名","评论","自行撰写","自定义回复"]
        if avoid.contains(where:hint.contains) {return false}
        let names=["和 codex 一起工作","与 codex 一起工作","向 codex 提问","询问 codex","给 codex 发消息",
                   "work with codex","ask codex","message codex","follow-up","follow up","ask anything",
                   "message chatgpt","和 chatgpt","发送消息","继续追问","提出后续","询问任何"]
        if names.contains(where:hint.contains){return true}
        guard lower,role=="AXTextArea" || editor else{return false}
        let controls=controls.map{$0.lowercased()}
        func has(_ tokens:[String])->Bool{controls.contains {name in tokens.contains(where:name.contains)}}
        let mic=has(["dictate","dictation","voice mode","start voice","听写","语音输入","语音模式","麦克风","语音对话"])
        let tools=has(["add files","attach","add photos","添加文件","上传文件","添加照片","附件","完全访问","full access","模型","model","gpt-","选择权限","permission"])
        let send=has(["send message","send prompt","stop generating","stop response","发送消息","发送提示","停止生成","停止回复"])
        return (mic && (tools || editor || hint.contains("codex"))) || (tools && send && editor)
    }
    static func pick(count:Int,overlay:Bool) throws {
        if overlay {throw Issue.overlay}
        guard count>0 else{throw Issue.editor}
        guard count==1 else{throw Issue.ambiguous}
    }
}

private func frameOf(_ e:AXUIElement)->CGRect? {
    guard let p=attr(e,"AXPosition"),let s=attr(e,"AXSize"),
          CFGetTypeID(p)==AXValueGetTypeID(),CFGetTypeID(s)==AXValueGetTypeID() else{return nil}
    var origin=CGPoint.zero,size=CGSize.zero
    guard AXValueGetValue(p as! AXValue,.cgPoint,&origin),AXValueGetValue(s as! AXValue,.cgSize,&size) else{return nil}
    return CGRect(origin:origin,size:size)
}

private func matchesComposer(_ e:AXUIElement,_ role:String,window:AXUIElement)->Bool{
    guard (attr(e,"AXEnabled") as? Bool) != false, (attr(e,"AXHidden") as? Bool) != true,
          let win=element(e,"AXWindow"),CFEqual(win,window),
          !["AXSearchField","AXSecureTextField"].contains(str(e,"AXSubrole")) else{return false}
    let location=frameOf(e),container=frameOf(window)
    var lower=false
    if let rect=location,let viewport=container {
        guard rect.width>=60,rect.height>0,viewport.intersects(rect) else{return false}
        lower=rect.maxY>viewport.midY
    }
    let labels=["AXPlaceholderValue","AXDescription","AXTitle","AXHelp"].map{str(e,$0)}
    let classes=(attr(e,"AXDOMClassList") as? [String] ?? []).map{$0.lowercased()}
    let rich=classes.contains("prosemirror") || classes.contains("tiptap") || str(e,"AXDOMIdentifier").lowercased()=="prompt-textarea"
    if ComposerMatcher.looksLikeChat(labels:labels,role:role,editor:rich,lower:lower,controls:[]) {return true}
    guard lower else{return false}
    // Unfocused web editors often have a visual placeholder but no AX label.
    // Require a small, single-editor composer with matching nearby controls.
    var root=e
    for _ in 0..<9 {
        guard let parent=element(root,"AXParent"),!["AXWebArea","AXWindow","AXDialog","AXSheet","AXPopover"].contains(str(parent,"AXRole")) else{break}
        root=parent
        var controls=[String](),editors=0,seen=0,blocked=false
        walk(root,limit:100){ item,r in
            seen+=1
            if r=="AXButton" || r=="AXPopUpButton" {controls.append(label(item))}
            if r=="AXTextArea" || r=="AXTextField" {editors+=1}
            if ["AXRadioGroup","AXRadioButton","AXMenu","AXDialog"].contains(r){blocked=true}
            return !blocked && editors<2
        }
        if blocked || editors>1 || seen>=100 {break}
        if editors==1 && ComposerMatcher.looksLikeChat(labels:labels,role:role,editor:rich,lower:lower,controls:controls){return true}
    }
    return false
}
func walk(_ root:AXUIElement,limit:Int,visit:(AXUIElement,String)->Bool){
    var list=[root],i=0
    while i<list.count && i<limit {
        let e=list[i];i+=1
        let role=str(e,"AXRole")
        if !visit(e,role){return}
        if ["AXStaticText","AXImage","AXMenuBar","AXButton","AXTextArea","AXTextField"].contains(role){continue}
        if let children=attr(e,"AXChildren") as? [AXUIElement]{list.append(contentsOf:children.prefix(limit))}
    }
}
enum Issue:String,Error {
    case target="请先打开 Codex 对话"
    case editor="未找到对话输入框"
    case overlay="请先收起菜单或弹窗"
    case ambiguous="找到多个输入框"
    case focus="输入框未获得焦点"
    case draft="已有草稿，未改动"
    case expired="录音已失效，未发送"
    case manual="已填入，请手动发送"
    case changed="窗口或对话已变，未发送"
    case typing="输入框未接收文字，可从菜单栏复制录音编号"
    case partial="输入内容不匹配，未发送"
    case unreadable="无法核对输入框，未发送"
    case pasteboard="剪贴板正忙，未发送"
    case submit="请检查输入框，必要时手动发送"
    var allowsLocalCapture:Bool { [.editor,.ambiguous,.overlay,.unreadable].contains(self) }
    var allowsRecovery:Bool { allowsLocalCapture || [.focus,.typing,.partial,.submit,.pasteboard,.draft].contains(self) }
}
// Some Codex builds expose only the window frame until an assistive client
// asks the app to publish its web contents. This never changes TCC or focus.
enum ComposerAccess {
    static func request(enhanced:Bool, set:(String)->AXError) {
        guard !enhanced else{return}
        if set("AXManualAccessibility") != .success {
            // The setter can report notImplemented while Chromium starts the
            // renderer asynchronously. Only the observed tree counts as ready.
            _=set("AXEnhancedUserInterface")
        }
    }
    static func request(_ ax:AXUIElement) {
        request(enhanced:attr(ax,"AXEnhancedUserInterface") as? Bool == true) { key in
            AXUIElementSetAttributeValue(ax,key as CFString,kCFBooleanTrue)
        }
    }
    static func prewarm() {
        guard let pid=foreground()?.processIdentifier else{return}
        DispatchQueue.global(qos:.userInitiated).async {
            guard AXIsProcessTrusted(),foreground()?.processIdentifier==pid else{return}
            let ax=AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(ax,0.35)
            request(ax)
        }
    }
    // A normal editor keeps the short lookup. A shell-only window may take
    // over two seconds to publish its first AXWebArea after a cold launch.
    static func retryDelay(attempt:Int,elapsed:TimeInterval,visited:Int,hasWebArea:Bool,
                           fields:Int,matches:Int,overlay:Bool)->TimeInterval? {
        guard matches==0,!overlay,visited<3000,elapsed<3.6 else{return nil}
        if attempt==0 {return 0.09}
        if attempt==1 {return 0.18}
        guard !hasWebArea,fields==0,visited<=32 else{return nil}
        return min(0.2,3.6-elapsed)
    }
}

struct Destination {
    let pid:pid_t
    let win:AXUIElement
    let field:AXUIElement
    let title:String
    let marker:AXUIElement?
    let tag:String
    var value:String?{
        let raw=attr(field,"AXValue") as? String
        let count=attr(field,"AXNumberOfCharacters") as? Int
        var content:String?
        if let n=count,n>0,n<=512 {
            var range=CFRange(location:0,length:n)
            var out:CFTypeRef?
            if let param=AXValueCreate(.cfRange,&range),
               AXUIElementCopyParameterizedAttributeValue(field,"AXStringForRange" as CFString,param,&out) == .success {
                content=out as? String
            }
        }
        return ComposerParagraph.resolve(raw:raw,range:content,count:count,
                                         paragraph:ComposerParagraph.inspect(field))
    }
    static func locate(diagnostic:Bool=false) throws -> Destination{
        guard let app=foreground() else{throw Issue.target}
        let ax=AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(ax,0.35)
        guard let win=element(ax,"AXFocusedWindow"),str(win,"AXSubrole") != "AXDialog" else{throw Issue.target}
        let originalTitle=str(win,"AXTitle")
        ComposerAccess.request(ax)
        let started=ProcessInfo.processInfo.systemUptime
        var attempt=0
        while true {
            guard foreground()?.processIdentifier==app.processIdentifier,
                  let now=element(ax,"AXFocusedWindow"),CFEqual(now,win),str(win,"AXTitle")==originalTitle else{throw Issue.changed}
            var editors=[AXUIElement](),marked=[AXUIElement](),overlay=false,visited=0,fields=0,web=false
            func consider(_ e:AXUIElement,_ role:String){
                guard role=="AXTextArea" || role=="AXTextField",
                      !editors.contains(where:{CFEqual($0,e)}) else{return}
                if matchesComposer(e,role,window:win){editors.append(e)}
            }
            if let focus=element(ax,"AXFocusedUIElement") {
                let role=str(focus,"AXRole")
                overlay=["AXMenuItem","AXMenu","AXPopover","AXDialog","AXSheet"].contains(role)
                consider(focus,role)
            }
            walk(win,limit:3000){ e,role in
                visited+=1
                if role=="AXWebArea" {web=true}
                if role=="AXTextArea" || role=="AXTextField" {fields+=1;consider(e,role)}
                else if role=="AXLink" || role=="AXRow" || role=="AXButton" {
                    if (attr(e,"AXSelected") as? Bool)==true || str(e,"AXARIACurrent")=="page"{marked.append(e)}
                }else if ["AXMenu","AXPopover","AXDialog","AXSheet"].contains(role) {
                    overlay=true
                }
                return true
            }
            // Hit testing only discovers AX elements. Never click a guessed location.
            if !overlay && (editors.isEmpty || visited==3000),let rect=frameOf(win) {
                for x in [0.42,0.61] {
                    for inset:CGFloat in [88,46,130] {
                        var hit:AXUIElement?
                        guard AXUIElementCopyElementAtPosition(ax,Float(rect.minX+rect.width*x),Float(rect.maxY-inset),&hit) == .success else{continue}
                        for _ in 0..<6 {
                            guard let node=hit else{break}
                            let role=str(node,"AXRole")
                            if role=="AXTextArea" || role=="AXTextField" {consider(node,role);break}
                            if ["AXButton","AXWindow","AXWebArea","AXDialog","AXPopover"].contains(role){break}
                            hit=element(node,"AXParent")
                        }
                    }
                }
            }
            let elapsed=ProcessInfo.processInfo.systemUptime-started
            if let delay=ComposerAccess.retryDelay(attempt:attempt,elapsed:elapsed,visited:visited,hasWebArea:web,
                                                   fields:fields,matches:editors.count,overlay:overlay) {
                attempt+=1
                Thread.sleep(forTimeInterval:delay)
                continue
            }
            if diagnostic {
                print("扫描节点 \(visited) · 网页 \(web) · 重试 \(attempt) · 文字控件 \(fields) · 对话框候选 \(editors.count) · 弹窗 \(overlay)")
            }
            try ComposerMatcher.pick(count:editors.count,overlay:overlay)
            let mark=marked.count==1 ? marked.first:nil
            let dest=Destination(pid:app.processIdentifier,win:win,field:editors[0],title:originalTitle,marker:mark,tag:mark.map(label) ?? "")
            // Locating a field is independent of its content. Read only for a real take.
            guard dest.valid() else{throw Issue.changed}
            return dest
        }
    }
    func valid()->Bool{
        guard foreground()?.processIdentifier==pid,
              let current=element(AXUIElementCreateApplication(pid),"AXFocusedWindow"),CFEqual(win,current),
              str(win,"AXTitle")==title,let owner=element(field,"AXWindow"),CFEqual(win,owner) else{return false}
        if let m=marker {
            if label(m) != tag || ((attr(m,"AXSelected") as? Bool) != true && str(m,"AXARIACurrent") != "page"){return false}
        }
        return true
    }
    func focused()->Bool{
        guard let current=element(AXUIElementCreateApplication(pid),"AXFocusedUIElement") else{return false}
        return CFEqual(field,current)
    }
    func sameEditor(as other:Destination)->Bool {
        sameWindow(as:other) && CFEqual(field,other.field)
    }
    func sameConversation(as other:Destination)->Bool {
        if sameEditor(as:other) {return true}
        let name=title.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        return sameWindow(as:other) && (marker != nil ||
            !["","codex","chatgpt","new chat","new thread","新聊天","新对话"].contains(name))
    }
    private func sameWindow(as other:Destination)->Bool {
        guard pid==other.pid,title==other.title,CFEqual(win,other.win) else{return false}
        switch (marker,other.marker) {
        case (nil,nil):return true
        case (let a?,let b?):return CFEqual(a,b) && tag==other.tag
        default:return false
        }
    }
    // Never replace selected text. Only append if AX confirms a collapsed
    // insertion point exactly at the end of the previously verified draft.
    private func atEnd(_ base:String)->Bool {
        if base.isEmpty {return true}
        guard let r=attr(field,"AXSelectedTextRange"),CFGetTypeID(r)==AXValueGetTypeID() else{return false}
        var range=CFRange()
        return AXValueGetValue(r as! AXValue,.cfRange,&range) && range.length==0 && range.location==base.utf16.count
    }
    func insert(_ edit:VoiceDraft.Edit)throws{
        let base=edit.base,text=edit.addition
        guard valid() else{throw Issue.changed}
        guard value==base else{throw Issue.draft}
        AXUIElementSetAttributeValue(field,"AXFocused" as CFString,kCFBooleanTrue)
        for _ in 0..<10 {
            if focused(){break}
            Thread.sleep(forTimeInterval:0.03)
        }
        guard valid() else{throw Issue.changed}
        guard focused() else{throw Issue.focus}
        guard value==base else{throw Issue.draft}
        if !atEnd(base) {
            var end=CFRange(location:base.utf16.count,length:0)
            guard let range=AXValueCreate(.cfRange,&end),
                  AXUIElementSetAttributeValue(field,"AXSelectedTextRange" as CFString,range) == .success,
                  atEnd(base) else{throw Issue.focus}
        }
        var lease:PasteLease?
        defer{if let saved=lease{DispatchQueue.main.sync{saved.restore()}}}
        func checkInsertion()throws{
            guard valid() else{throw Issue.changed}
            guard focused(),atEnd(base) else{throw Issue.focus}
            guard let current=value else{throw Issue.unreadable}
            guard current==base else{throw Issue.draft}
        }
        try deliverReference(text,after:base,read:{
            guard self.focused(),self.valid() else{return nil}
            return self.value
        },direct:{
            try checkInsertion()
            _=AXUIElementSetAttributeValue(self.field,"AXSelectedText" as CFString,text as CFString)
        },paste:{
            try checkInsertion()
            let saved=DispatchQueue.main.sync{PasteLease(text)}
            guard let saved=saved else{throw Issue.pasteboard}
            lease=saved
            try checkInsertion()
            guard DispatchQueue.main.sync(execute:{saved.current}) else{throw Issue.pasteboard}
            guard let src=CGEventSource(stateID:.privateState),
                  let down=CGEvent(keyboardEventSource:src,virtualKey:CGKeyCode(kVK_ANSI_V),keyDown:true),
                  let up=CGEvent(keyboardEventSource:src,virtualKey:CGKeyCode(kVK_ANSI_V),keyDown:false) else{throw Issue.typing}
            down.flags=[.maskCommand];up.flags=[.maskCommand]
            down.postToPid(self.pid);up.postToPid(self.pid)
        },wait:{Thread.sleep(forTimeInterval:0.04)})
    }
    // A send icon can be an AXImage inside the button. Never click coordinates.
    private func exposed(_ button:AXUIElement)->Bool {
        guard let rect=frameOf(button),!rect.isEmpty else{return false}
        var node:AXUIElement?
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(),Float(rect.midX),
                      Float(rect.midY),&node) == .success else{return false}
        for _ in 0..<5 {
            guard let current=node else{break}
            if CFEqual(button,current){return true}
            node=element(current,"AXParent")
        }
        return false
    }
    private func submitControl()throws->AXUIElement?{
        var root=field
        for _ in 0..<8 {
            guard let parent=element(root,"AXParent"),!["AXWindow","AXWebArea"].contains(str(parent,"AXRole")) else{break}
            root=parent
            var matches=[AXUIElement](),blocked=false,editors=0,seen=0
            walk(root,limit:120){ e,role in
                seen+=1
                if role=="AXTextArea" || role=="AXTextField" {editors+=1}
                if ["AXRadioButton","AXRadioGroup","AXPopover","AXMenu","AXDialog","AXSheet"].contains(role){blocked=true}
                if role=="AXButton"{
                    let name=label(e).lowercased()
                    if SubmitControl.accepts(name) {matches.append(e)}
                    if SubmitControl.blocks(name) {blocked=true}
                }
                return true
            }
            if blocked || editors>1 || seen>=120 || matches.count>1 {throw Issue.manual}
            if let button=matches.first {
                guard editors==1,attr(button,"AXEnabled") as? Bool==true,exposed(button) else{return nil}
                return button
            }
        }
        return nil
    }
    func send(_ text:String)throws{
        // Electron may report AXPress success while leaving the draft untouched.
        // Wait for the matching button *before* dispatch. Never repeat a key.
        let deadline=ProcessInfo.processInfo.systemUptime+1.6
        repeat {
            guard valid(),focused(),value==text else{throw Issue.submit}
            if let button=try submitControl() {
                guard let src=CGEventSource(stateID:.privateState),
                      let down=CGEvent(keyboardEventSource:src,virtualKey:CGKeyCode(kVK_Return),keyDown:true),
                      let up=CGEvent(keyboardEventSource:src,virtualKey:CGKeyCode(kVK_Return),keyDown:false)
                      else{throw Issue.manual}
                down.flags=[];up.flags=[]
                guard SubmitControl.accepts(label(button)),attr(button,"AXEnabled") as? Bool==true,
                      valid(),focused(),atEnd(text),value==text else{throw Issue.manual}
                down.postToPid(pid);up.postToPid(pid)
                return
            }
            Thread.sleep(forTimeInterval:0.06)
        }while ProcessInfo.processInfo.systemUptime<deadline
        throw Issue.manual
    }
}

enum SubmitControl {
    static func accepts(_ name:String)->Bool {
        ["send","send message","send prompt","send now","submit","发送","发送消息","发送提示","立即发送",
         "排队","加入队列","queue","queue message","queue prompt","add to queue"].contains(name.lowercased())
    }
    static func blocks(_ name:String)->Bool {
        let key=name.lowercased()
        return ["skip","跳过","stop","stop generating","stop response","停止","停止生成","停止回复"].contains(key)
            || ["remove attachment","remove file","remove image","移除附件","移除文件","移除图片","删除附件","删除图片"].contains(where:key.contains)
    }
}

protocol DeliveryEditor {
    static func locate(diagnostic:Bool)throws->Self
    var value:String? {get}
    func sameEditor(as other:Self)->Bool
    func sameConversation(as other:Self)->Bool
    func valid()->Bool
    func insert(_ edit:VoiceDraft.Edit)throws
    func send(_ text:String)throws
}
extension Destination:DeliveryEditor {}

// Snapshot at key-down, independently of slow writes. Never retain user text.
struct TakeTarget<Editor:DeliveryEditor> {
    let editor:Editor
    let wasEmpty:Bool
    let precedingReference:String?

    static func locate()throws->TakeTarget {
        let editor=try Editor.locate(diagnostic:false)
        guard let value=editor.value else{throw Issue.unreadable}
        let prefix="请听原声 "
        let suffix=value.dropFirst(prefix.count)
        let reference=value.hasPrefix(prefix) && suffix.count==32 && suffix.allSatisfy(\.isHexDigit) ? String(suffix) : nil
        return TakeTarget(editor:editor,wasEmpty:value.isEmpty,precedingReference:reference)
    }
}

// Accessed only on the serial writer queue. A verified draft may be extended,
// but never sent automatically, even if the next take uses a shortcut.
final class ComposerWriter<Editor:DeliveryEditor> {
    private var draft:(Editor,VoiceDraft)?
    private var submitted:(before:Editor,after:Editor,id:String)?

    func deliver(_ id:String,to target:TakeTarget<Editor>,source:RecordingSource,inbox:Inbox)throws->String{
        let editor=try Editor.locate(diagnostic:false)
        guard editor.valid() else{throw Issue.changed}
        // Only follow a replacement witnessed during our last verified
        // submission. A title match alone never authorizes a new edit.
        let overlap=submitted.flatMap { receipt in
            receipt.after.sameEditor(as:editor) && receipt.before.sameEditor(as:target.editor) ? receipt.id:nil
        }
        if !editor.sameEditor(as:target.editor) {
            guard overlap != nil,editor.value=="",
                  target.wasEmpty || overlap==target.precedingReference else{throw Issue.changed}
        }
        let previous=draft.flatMap { $0.0.sameEditor(as:editor) ? $0.1:nil }
        let justSent=overlap != nil && overlap==target.precedingReference
        let edit=try VoiceDraft.plan(id:id,source:source,initiallyEmpty:target.wasEmpty || justSent,
                                     field:editor.value,previous:previous,available:inbox.available)
        submitted=nil
        try editor.insert(edit)
        let text=edit.draft.text
        guard editor.valid(),editor.value==text else{throw Issue.partial}
        draft=(editor,edit.draft)
        if !edit.autoSubmit {
            return edit.draft.ids.count>1 ? "已填入 \(edit.draft.ids.count) 段 · 请手动发送" : "已填入原声 · 请手动发送"
        }
        Thread.sleep(forTimeInterval:0.12)
        guard inbox.available(id) else{throw Issue.expired}
        do { try editor.send(text) }
        catch Issue.manual { return Issue.manual.rawValue }
        catch { draft=nil;throw error }
        draft=nil
        let deadline=ProcessInfo.processInfo.systemUptime+2
        repeat {
            Thread.sleep(forTimeInterval:0.08)
            guard let current=try? Editor.locate(diagnostic:false) else{continue}
            guard editor.sameConversation(as:current),current.valid() else{throw Issue.submit}
            if current.value=="" {
                submitted=(editor,current,id)
                return "已提交到 Codex"
            }
            if let remaining=current.value,remaining != text {throw Issue.submit}
        }while ProcessInfo.processInfo.systemUptime<deadline
        throw Issue.submit
    }
}
