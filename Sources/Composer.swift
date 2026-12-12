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
        let send=controls.contains(where:{["发送","排队","send","queue"].contains($0)}) || has(["send message","send prompt","stop generating","stop response","发送消息","发送提示","停止生成","停止回复"])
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
    case draft="输入框正在变化"
    case expired="录音已失效，未发送"
    case changed="窗口或对话已变，未发送"
    case typing="未能填入，请重试"
    case partial="输入内容不匹配，未发送"
    case unreadable="无法核对输入框，未发送"
    case pasteboard="剪贴板正忙，未发送"
    var allowsLocalCapture:Bool { [.editor,.ambiguous,.overlay,.unreadable].contains(self) }
    var allowsRecovery:Bool { allowsLocalCapture || [.focus,.typing,.partial,.pasteboard,.draft].contains(self) }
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
        if let n=count,n>0,n<=65536 {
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
    private func sameWindow(as other:Destination)->Bool {
        guard pid==other.pid,title==other.title,CFEqual(win,other.win) else{return false}
        switch (marker,other.marker) {
        case (nil,nil):return true
        case (let a?,let b?):return CFEqual(a,b) && tag==other.tag
        default:return false
        }
    }
    // Never replace selected text. Only append if AX confirms a collapsed
    // insertion point exactly at the end of the current draft.
    private func atEnd(_ base:String)->Bool {
        if base.isEmpty {return value==""}
        guard let r=attr(field,"AXSelectedTextRange"),CFGetTypeID(r)==AXValueGetTypeID() else{return false}
        var range=CFRange()
        return AXValueGetValue(r as! AXValue,.cfRange,&range) && range.length==0 && range.location==base.utf16.count
    }
    private func command(_ key:CGKeyCode)throws{
        guard valid(),focused() else{throw Issue.changed}
        guard let src=CGEventSource(stateID:.privateState),
              let down=CGEvent(keyboardEventSource:src,virtualKey:key,keyDown:true),
              let up=CGEvent(keyboardEventSource:src,virtualKey:key,keyDown:false) else{throw Issue.typing}
        down.flags=[.maskCommand];up.flags=[.maskCommand]
        down.postToPid(pid);up.postToPid(pid)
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
            if let range=AXValueCreate(.cfRange,&end){
                _=AXUIElementSetAttributeValue(field,"AXSelectedTextRange" as CFString,range)
            }
            for _ in 0..<5 {
                if atEnd(base){break}
                Thread.sleep(forTimeInterval:0.025)
            }
            // ProseMirror can ignore AXSelectedTextRange. Cmd+Down moves
            // the caret without editing or replacing a user selection.
            if !atEnd(base) {
                guard valid(),focused(),value==base else{throw Issue.changed}
                try command(CGKeyCode(kVK_DownArrow))
                for _ in 0..<10 {
                    if atEnd(base){break}
                    Thread.sleep(forTimeInterval:0.03)
                }
                guard atEnd(base) else{throw Issue.focus}
            }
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
            try command(CGKeyCode(kVK_ANSI_V))
        },wait:{Thread.sleep(forTimeInterval:0.04)})
    }
}

// All recording gestures use this one capability. There is no submit operation.
protocol DeliveryEditor {
    static func locate(diagnostic:Bool)throws->Self
    var value:String? {get}
    func sameEditor(as other:Self)->Bool
    func valid()->Bool
    func insert(_ edit:VoiceDraft.Edit)throws
}
extension Destination:DeliveryEditor {}

struct TakeTarget<Editor:DeliveryEditor> {
    let editor:Editor
    static func locate()throws->TakeTarget {
        TakeTarget(editor:try Editor.locate(diagnostic:false))
    }
}

final class ComposerWriter<Editor:DeliveryEditor> {
    func deliver(_ id:String,to target:TakeTarget<Editor>,available:(String)->Bool)throws->String{
        // Re-read each take when it reaches the head of the FIFO. Changes
        // made while speaking (including a completed earlier take) survive.
        for attempt in 0...3 {
            do {
                let editor=try Editor.locate(diagnostic:false)
                guard editor.valid(),target.editor.valid(),editor.sameEditor(as:target.editor) else{throw Issue.changed}
                let edit=try VoiceDraft.plan(id:id,field:editor.value,available:available)
                if !edit.addition.isEmpty {try editor.insert(edit)}
                guard editor.valid(),let value=editor.value,
                      value.contains("请听原声 "+id) else{throw Issue.partial}
                return "已填入 · 可继续录，最后点发送"
            }catch let issue as Issue {
                // Retry only before an insertion or when the original field
                // still has a verified identity. Never blindly paste twice.
                guard attempt<3,[Issue.draft,.focus,.editor,.overlay].contains(issue),target.editor.valid() else{throw issue}
                Thread.sleep(forTimeInterval:0.12*Double(attempt+1))
            }
        }
        throw Issue.typing
    }
}

// The panel supplies no text. Its only capability is a short-lived, random
// reference minted here and bound to the editor present when recording began.
final class PanelDrafts<Editor:DeliveryEditor> {
    private struct Session {
        let target:TakeTarget<Editor>
        var time:TimeInterval
        var used=false
    }
    private var sessions=[String:Session]()
    private let queue=DispatchQueue(label:"local.neko.panel")
    private var now:TimeInterval {ProcessInfo.processInfo.systemUptime}
    private var closed=false
    private func prune(){sessions=sessions.filter{now-$0.value.time < ($0.value.used ? 600 : 240)}}
    var pending:Bool {queue.sync{prune();return !sessions.isEmpty}}
    func freezeIfIdle()->Bool {queue.sync{prune();guard sessions.isEmpty else{return false};closed=true;return true}}
    func resume(){queue.sync{closed=false}}
    func open()throws->String {
        let target=try TakeTarget<Editor>.locate()
        return try queue.sync {
            prune()
            guard !closed,sessions.count<10 else{throw Issue.editor}
            let id=UUID().uuidString.lowercased().replacingOccurrences(of:"-",with:"")
            sessions[id]=Session(target:target,time:now)
            return id
        }
    }
    func finish(_ id:String,writer:ComposerWriter<Editor>)throws {
        let target:TakeTarget<Editor>=try queue.sync {
            prune()
            guard var item=sessions[id],!item.used else{throw Issue.expired}
            item.used=true;item.time=now;sessions[id]=item
            return item.target
        }
        _=try writer.deliver(id,to:target,available:{key in self.queue.sync{self.sessions[key] != nil}})
    }
    func release(_ id:String){queue.sync{sessions[id]=nil}}
}
