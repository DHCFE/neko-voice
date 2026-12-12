import AppKit
import AVFoundation
import Carbon

final class HUD:NSView {
    var message="" {didSet{needsDisplay=true}}
    var levels=[CGFloat](repeating:0,count:19)
    var live=false
    var recovery=false
    var localOnly=false
    var mode:RecordingSource = .shortcut
    override func draw(_ dirtyRect:NSRect){
        NSColor(calibratedWhite:0.09,alpha:0.96).setFill()
        NSBezierPath(roundedRect:bounds,xRadius:22,yRadius:22).fill()
        let attrs:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:14,weight:.medium),.foregroundColor:NSColor.white]
        let s=message as NSString
        let x=live ? 35 : recovery ? 19 : max(4,(bounds.width-s.size(withAttributes:attrs).width)/2)
        s.draw(at:NSPoint(x:x,y:16),withAttributes:attrs)
        if live{
            NSColor.systemOrange.setFill()
            NSBezierPath(ovalIn:NSRect(x:15,y:20,width:9,height:9)).fill()
            for (i,v) in levels.enumerated(){
                let h=3+min(24,sqrt(v)*37)
                NSBezierPath(roundedRect:NSRect(x:105+CGFloat(i)*5,y:24-h/2,width:3,height:h),xRadius:1.5,yRadius:1.5).fill()
            }
            ((localOnly ? "仅暂存" : mode == .buttonTap ? "再点结束" : mode == .buttonHold ? "松开填入" : "Esc 取消") as NSString).draw(at:NSPoint(x:214,y:17),withAttributes:[.font:NSFont.systemFont(ofSize:12),.foregroundColor:NSColor.lightGray])
        }
    }
}
private final class PanelResult {var ok=false}
class Helper:NSObject,NSApplicationDelegate, NSMenuDelegate {
    private var permissionTimer:Timer?
    private var lastAccess:String?
    let inbox=Inbox()
    let settings=SetupState()
    private lazy var window=setupWindow(settings)
    private var conflict=false
    private var hasShownSetup=false
    private let floating=MicPanel()
    private var mode:RecordingSource = .shortcut
    private let visibility=NSMenuItem(title:"显示桌面录音键",action:#selector(toggleMic),keyEquivalent:"")
    private func syncMic(){
        visibility.state=settings.showMic ? .on:.off
        if settings.showMic && foreground() != nil {
            if !floating.isVisible {floating.restore();floating.orderFrontRegardless()}
        }else{
            floating.mic.resetPointer()
            floating.orderOut(nil)
        }
    }
    @objc func toggleMic(){
        guard !held,!sending else{return}
        settings.showMic.toggle()
        UserDefaults.standard.set(!settings.showMic,forKey:"hideFloatingMic")
        syncMic();checkPermissions()
    }
    @objc func displayChanged(){
        floating.restore()
    }
    private func micMenu()->NSMenu {
        let choices=NSMenu()
        refreshMissed()
        if !missed.isEmpty,let submenu=missedItem.submenu?.copy() as? NSMenu {
            let root=NSMenuItem(title:missedItem.title,action:nil,keyEquivalent:"")
            root.submenu=submenu
            choices.addItem(root)
            choices.addItem(.separator())
        }
        for (title,action) in [("原声设置…",#selector(showSetup)),("隐藏桌面录音键",#selector(toggleMic))]{
            let item=NSMenuItem(title:title,action:action,keyEquivalent:"")
            item.target=self;choices.addItem(item)
        }
        let update=NSMenuItem(title:settings.updateTitle,action:#selector(UpdateMenu.check),keyEquivalent:"")
        update.target=updates
        choices.addItem(update)
        return choices
    }
    private func handleTap(){
        if !held {begin(.buttonTap)}
        else if mode == .buttonHold {
            mode = .buttonTap
            hud.mode=mode;floating.mic.source=mode
        } else if mode == .buttonTap {end()}
    }
    @objc func showSetup(){
        guard !held,!sending else{return}
        checkPermissions()
        settings.hasReference=unsent.map { inbox.available($0) } ?? false
        hasShownSetup=true
        NSApp.activate(ignoringOtherApps:true)
        window.makeKeyAndOrderFront(nil)
        watchPermissions()
    }
    func openCodex(){
        guard let url=NSWorkspace.shared.urlForApplication(withBundleIdentifier:"com.openai.codex") else{
            alert("请先打开 Codex 桌面应用。");return
        }
        window.close()
        NSWorkspace.shared.openApplication(at:url,configuration:.init()){ _,error in
            if error != nil {DispatchQueue.main.async { self.display("请手动打开 Codex") }}
        }
    }
    let bar=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let menu=NSMenu(),status=NSMenuItem()
    let rescue=NSMenuItem(title:"复制待取的录音编号",action:#selector(copyLast),keyEquivalent:"")
    var unsent:String?
    private var missed=[(id:String,when:Date,check:Bool)]()
    private let missedItem=NSMenuItem(title:"找回录音",action:nil,keyEquivalent:"")
    private func refreshMissed(){
        missed.removeAll{!inbox.available($0.id)}
        missedItem.isHidden=missed.isEmpty
        let choices=NSMenu()
        let time=DateFormatter()
        time.dateFormat="HH:mm:ss"
        for (index,note) in missed.enumerated() {
            let suffix=note.check ? " · 请核对是否已发送" : " · 复制编号"
            let item=NSMenuItem(title:"第 \(index+1) 段  "+time.string(from:note.when)+suffix,action:#selector(copyMissed(_:)),keyEquivalent:"")
            item.target=self
            item.representedObject=note.id
            choices.addItem(item)
        }
        missedItem.submenu=choices
    }
    @objc func copyMissed(_ item:NSMenuItem){
        guard let id=item.representedObject as? String else{return}
        copyID(id)
    }
    var localOnly:Issue?
    private lazy var recoveryButton:NSButton = {
        let button=NSButton(title:"重新填入",target:self,action:#selector(retryDraft))
        button.frame=NSRect(x:0,y:9,width:94,height:30)
        button.bezelStyle = .rounded
        button.isHidden=true
        hud.addSubview(button)
        return button
    }()
    func keepForManualSend(_ id:String, _ reason:Issue,visible:Bool=true) {
        missed.removeAll{!inbox.available($0.id)}
        missed.append((id,Date(),[.partial,.unreadable].contains(reason)))
        unsent=id
        rescue.isHidden=false
        settings.hasReference=true
        guard visible else{return}
        let message:String
        switch reason {
        case .editor: message="没找到输入框 · 未发送"
        case .overlay: message="请收起弹窗后重试 · 未发送"
        case .ambiguous: message="有多个输入框 · 未发送"
        case .focus: message="输入框没有焦点 · 未发送"
        case .typing: message="无法填入 · 未发送"
        default: message=reason.rawValue
        }
        display(message,recovery:true)
    }
    @objc private func retryDraft(){
        guard !held,!sending,foreground() != nil,let id=unsent,inbox.available(id) else{return}
        panel.orderOut(nil)
        pipeline.serialize {
            let result=Result{try self.writer.deliver(id,to:.locate(),available:self.inbox.available)}
            DispatchQueue.main.async {
                guard !self.held else{return}
                switch result {
                case .success(let message):
                    self.missed.removeAll{$0.id==id}
                    self.display(message)
                case .failure(let error):
                    self.display((error as? Issue)?.rawValue ?? "未能填入",recovery:true)
                }
            }
        }
    }
    @objc func copyLast(){
        guard let id=unsent else{return}
        copyID(id)
    }
    private func copyID(_ id:String) {
        guard !held,!sending else{return}
        guard inbox.available(id) else{display("引用已过期或已被读取");return}
        let board=NSPasteboard.general
        board.clearContents()
        guard board.setString("请听原声 "+id,forType:.string) else{
            display("剪贴板正忙",recovery:true);return
        }
        display("已复制 · 请勿重复发送")
    }
    let hud=HUD(frame:NSRect(x:0,y:0,width:284,height:48))
    let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    var hot:EventHotKeyRef?
    var escapeKeys=[EventHotKeyRef]()
    var capture:Capture?,timer:Timer?,hide:Timer?
    var started=Date()
    private var takes=TakeSequence()
    private var held:Bool {takes.recording}
    private var sending:Bool {takes.delivering}
    private let pipeline=TakePipeline<TakeTarget<Destination>>()
    private let writer=ComposerWriter<Destination>()
    private let updates=UpdateMenu()
    private var upgrading=false
    private let panelDrafts=PanelDrafts<Destination>()
    private var activation=0
    func applicationDidFinishLaunching(_ notification:Notification){
        inbox.panelPending={ [weak self] in self?.panelDrafts.pending ?? false }
        inbox.panel={ [weak self] op,id in
            guard let self=self else{return "E"}
            if op=="Z" {self.panelDrafts.release(id);return "K"}
            guard AXIsProcessTrusted(),foreground() != nil else{return "E"}
            if op=="B" {return (try? self.panelDrafts.open()) ?? "E"}
            let done=DispatchSemaphore(value:0)
            let result=PanelResult()
            self.pipeline.serialize {
                defer{done.signal()}
                do{try self.panelDrafts.finish(id,writer:self.writer);result.ok=true}catch{}
            }
            return done.wait(timeout:.now()+9) == .success && result.ok ? "K":"E"
        }
        do{try inbox.start()}catch{alert("无法启动本地连接。请检查原声是否已运行。");NSApp.terminate(nil);return}
        bar.button?.image=NSImage(systemSymbolName:"waveform.circle",accessibilityDescription:"原声")
        bar.button?.toolTip="原声 · "+settings.shortcut.title
        bar.menu=menu;menu.delegate=self
        menu.addItem(status);rescue.target=self;rescue.isHidden=true;menu.addItem(rescue)
        missedItem.isHidden=true;menu.addItem(missedItem)
        menu.addItem(.separator())
        updates.canInstall={ [weak self] in
            guard let self=self else{return false}
            return UpdatePolicy.allowed(recording:self.held,writing:self.sending,pending:self.inbox.hasPending || self.panelDrafts.pending)
        }
        updates.freeze={ [weak self] in
            guard let self=self,self.panelDrafts.freezeIfIdle() else{return false}
            self.upgrading=true
            return true
        }
        updates.resume={ [weak self] in self?.upgrading=false;self?.panelDrafts.resume() }
        updates.notify={ [weak self] msg in
            guard let self=self,!self.held,!self.sending else{return}
            self.display(msg)
        }
        updates.offer={ [weak self] version in
            self?.bar.button?.title=version==nil ? "" : " ↑"
            self?.settings.updateTitle=version.map{"更新到 "+$0+"…"} ?? "检查更新…"
        }
        updates.install(in:menu)
        settings.checkUpdates={ [weak self] in self?.updates.check() }
        menu.addItem(.separator())
        visibility.target=self;menu.addItem(visibility)
        floating.mic.source=nil
        floating.mic.style=settings.style
        settings.selectStyle={ [weak self] choice in
            guard let self=self,!self.held,!self.sending else{return}
            self.settings.style=choice
            self.floating.mic.style=choice
            UserDefaults.standard.set(choice.rawValue,forKey:"floatingStyle")
            if !self.settings.showMic {self.toggleMic()} else {self.checkPermissions()}
        }
        floating.mic.start={ [weak self] source in self?.begin(source) }
        floating.mic.tap={ [weak self] in self?.handleTap() }
        floating.mic.release={ [weak self] in
            guard let self=self,self.mode.releaseEndsRecording else{return}
            self.end()
        }
        floating.mic.abandon={ [weak self] in
            guard let self=self,self.held,self.mode == .buttonHold else{return}
            _=self.reset();self.panel.orderOut(nil);self.checkPermissions()
        }
        floating.mic.options={ [weak self] in self?.micMenu() }
        settings.changeMic={ [weak self] _ in self?.toggleMic() }
        NotificationCenter.default.addObserver(self,selector:#selector(displayChanged),name:NSApplication.didChangeScreenParametersNotification,object:nil)
        for (title,action) in [("录音键、快捷键与权限…",#selector(showSetup)),("在访达中显示此版本",#selector(reveal)),("使用说明",#selector(info)),("退出原声",#selector(quit))]{
            let item=NSMenuItem(title:title,action:action,keyEquivalent:"");item.target=self;menu.addItem(item)
        }
        panel.backgroundColor = .clear;panel.isOpaque=false;panel.hasShadow=true;panel.level = .statusBar
        panel.ignoresMouseEvents=true;panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.contentView=hud;panel.hidesOnDeactivate=false
        var types=[EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed)),EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyReleased))]
        InstallEventHandler(GetApplicationEventTarget(),{_,event,ctx in
            guard let ctx=ctx,let event=event else{return OSStatus(eventNotHandledErr)}
            var key=EventHotKeyID()
            guard GetEventParameter(event,EventParamName(kEventParamDirectObject),EventParamType(typeEventHotKeyID),nil,MemoryLayout<EventHotKeyID>.size,nil,&key)==noErr,key.signature==0x4e454b4f else{return OSStatus(eventNotHandledErr)}
            let helper=Unmanaged<Helper>.fromOpaque(ctx).takeUnretainedValue()
            if GetEventKind(event)==UInt32(kEventHotKeyPressed){
                if key.id==2{helper.cancel("已取消")}else{helper.begin(.shortcut)}
            }else if key.id==1 && helper.mode == .shortcut {helper.end()}
            return noErr
        },2,&types,Unmanaged.passUnretained(self).toOpaque(),nil)
        let nc=NSWorkspace.shared.notificationCenter
        nc.addObserver(self,selector:#selector(refresh),name:NSWorkspace.didActivateApplicationNotification,object:nil)
        nc.addObserver(self,selector:#selector(sleepNow),name:NSWorkspace.willSleepNotification,object:nil)
        nc.addObserver(self,selector:#selector(refresh),name:NSWorkspace.didWakeNotification,object:nil)
        settings.changeShortcut={ [weak self] choice in
            guard let self=self,!self.held,!self.sending else{return}
            self.unregister()
            self.conflict=false
            self.settings.preferred=choice
            self.settings.active=nil
            UserDefaults.standard.set(choice.rawValue, forKey:"shortcut")
            self.refresh()
        }
        settings.grantMic={ [weak self] in self?.setup() }
        settings.grantAX={ [weak self] in self?.requestAccessibility() }
        settings.reveal={ [weak self] in self?.reveal() }
        settings.finish={ [weak self] in self?.openCodex() }
        settings.quit={ [weak self] in self?.quit() }
        settings.rescue={ [weak self] in self?.copyLast() }
        refresh()
        if UserDefaults.standard.integer(forKey:"guideVersion")<2 {
            UserDefaults.standard.set(2,forKey:"guideVersion")
            showSetup()
        }else if !ready {
            display(permissionHint);watchPermissions()
        }
    }
    var ready:Bool {AXIsProcessTrusted() && AVCaptureDevice.authorizationStatus(for:.audio) == .authorized}
    func alert(_ t:String){
        NSApp.activate(ignoringOtherApps:true)
        let a=NSAlert();a.messageText="原声 · Voice Note";a.informativeText=t;a.runModal()
    }
    var permissionHint:String {
        if AVCaptureDevice.authorizationStatus(for:.audio) != .authorized {return "麦克风未启用 · 在 Codex 按 \(settings.shortcut.title)设置"}
        return "辅助功能未启用 · 在 Codex 按 \(settings.shortcut.title)设置"
    }
    func menuWillOpen(_ menu:NSMenu){
        refreshMissed()
        rescue.isHidden = !(unsent.map { inbox.available($0) } ?? false)
        refresh()
    }
    @objc func reveal(){NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])}
    func checkPermissions(){
        let authorization=AVCaptureDevice.authorizationStatus(for:.audio)
        let mic=authorization == .authorized
        let ax=AXIsProcessTrusted()
        bar.button?.toolTip="原声 · "+settings.shortcut.title
        inbox.report(mic:mic,ax:ax,busy:held || sending,shortcut:settings.shortcut.title,
                     registered:hot != nil,conflict:conflict,floating:floating.isVisible,style:settings.style.rawValue)
        if settings.microphone != authorization {settings.microphone=authorization}
        if settings.accessibility != ax {settings.accessibility=ax}
        if settings.conflict != conflict {settings.conflict=conflict}
        let state="mic=\(mic) ax=\(ax)"
        if state != lastAccess {
            NSLog("NekoVoice permissions %@",state)
            if mic && ax && lastAccess != nil && !held && !sending {display("权限已就绪 · 回到 Codex 按住 \(settings.shortcut.title)")}
            lastAccess=state
        }
        if mic && ax {permissionTimer?.invalidate();permissionTimer=nil}
        if conflict {status.title="快捷键冲突 · \(settings.shortcut.title)";return}
        status.title=mic && ax ? "\(settings.shortcut.title)  ·  "+(hot==nil ? "等待 Codex":"按住说话") : (mic ? "待允许 · 辅助功能":"待允许 · 麦克风")
    }
    func watchPermissions(){
        permissionTimer?.invalidate()
        let deadline=Date().addingTimeInterval(120)
        let t=Timer(timeInterval:2,repeats:true){ [weak self] timer in
            guard let self=self,(Date()<deadline || (self.hasShownSetup && self.window.isVisible)) else{timer.invalidate();return}
            self.checkPermissions()
        }
        permissionTimer=t
        RunLoop.main.add(t,forMode:.common)
    }
    private var askedForAccessibility = false
    private func requestAccessibility(){
        guard !AXIsProcessTrusted() else {checkPermissions();return}
        if askedForAccessibility { openPrivacy("Accessibility"); return }
        askedForAccessibility = true
        watchPermissions()
        // Register this exact signed app with macOS after a user click.
        let options=[kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String:true] as CFDictionary
        _=AXIsProcessTrustedWithOptions(options)
    }
    func openPrivacy(_ key:String){
        watchPermissions()
        if let url=URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_"+key){
            NSWorkspace.shared.open(url)
        }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSetup()
        return false
    }
    private var requestingMic = false
    @objc func setup(){
        guard !requestingMic, !held, !sending else { return }
        checkPermissions()
        let mic=AVCaptureDevice.authorizationStatus(for:.audio)
        if mic == .notDetermined {
            requestingMic = true; settings.requesting=true
            AVCaptureDevice.requestAccess(for:.audio){allowed in DispatchQueue.main.async{
                self.requestingMic = false; self.settings.requesting=false
                self.checkPermissions()
                if !allowed { self.display(self.permissionHint) }
                if allowed && !AXIsProcessTrusted() && (!self.hasShownSetup || !self.window.isVisible) {self.showSetup()}
            }}
        }else if mic != .authorized {openPrivacy("Microphone")}
        else if !AXIsProcessTrusted(){openPrivacy("Accessibility")}
        else {display("权限已就绪 · 回到 Codex 按住 \(settings.shortcut.title)")}
    }
    @objc func info(){alert("按住 \(settings.shortcut.title) 或桌面图标说话，松开填入。轻点图标也能录，再点一次或停顿约两秒结束。按 Esc 取消当前录音。\\n\\n每段都追加到已有文字后，最后由你点「发送」。每段限 2 分钟，最多暂存 10 段，请在第一段录完后 10 分钟内发送。")}
    @objc func quit(){NSApp.terminate(nil)}
    @objc func sleepNow(){activation+=1;if held{cancel("已取消")}}
    func unregister(){
        if let h=hot {UnregisterEventHotKey(h);hot=nil}
    }
    @objc func refresh(){
        syncMic()
        if foreground()==nil{
            activation+=1
            if held{cancel("已离开 Codex，未发送")}
            unregister()
        }else if hot==nil {
            // Pay the web accessibility startup cost before the first tap.
            ComposerAccess.prewarm()
            let previous=settings.active
            let selected=settings.preferred.choose { choice in
                var handle:EventHotKeyRef?
                let result=RegisterEventHotKey(UInt32(kVK_Space),choice.modifiers,
                    EventHotKeyID(signature:0x4e454b4f,id:1),GetApplicationEventTarget(),0,&handle)
                guard result==noErr,let handle=handle else{return false}
                hot=handle
                return true
            }
            settings.active=selected
            if let choice=selected, choice != previous, choice != settings.preferred {
                display("快捷键已占用 · 改用 "+choice.title)
            }
            if selected==nil && !conflict {display("快捷键冲突 · 请在原声窗口更改")}
            conflict = selected==nil
        }
        checkPermissions()
    }
    func display(_ text:String,live:Bool=false,recovery:Bool=false){
        hide?.invalidate();hud.live=live;hud.message=text
        let frame=((floating.isVisible ? floating.screen : nil) ?? NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? .zero
        let w=max(284,(text as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:14,weight:.medium)]).width+(recovery ? 134 : 48))
        hud.recovery=recovery;hud.localOnly=false
        panel.ignoresMouseEvents = !recovery
        recoveryButton.isHidden = !recovery
        recoveryButton.setFrameOrigin(NSPoint(x:w-105,y:9))
        panel.setFrame(NSRect(x:frame.midX-w/2,y:frame.minY+54,width:w,height:48),display:true)
        panel.orderFrontRegardless()
        if !live{hide=Timer.scheduledTimer(withTimeInterval:recovery ? 12 : 2.5,repeats:false){_ in self.panel.orderOut(nil)}}
    }
    func begin(_ inputMode:RecordingSource){
        guard !upgrading,!held,foreground() != nil else{return}
        guard inbox.hasRoom else{display("已有 10 段待取，请先发送或等待取件");return}
        guard ready else {
            if AVCaptureDevice.authorizationStatus(for:.audio) == .notDetermined {setup()}
            else {showSetup()}
            return
        }
        guard let serial=takes.begin() else{return}
        localOnly=nil;mode=inputMode
        hud.mode=mode;floating.mic.source=mode;checkPermissions()
        let maskSet:Set<UInt32> = mode != .shortcut ? [0] : Set([UInt32(0),settings.shortcut.modifiers,
                         settings.shortcut.modifiers & UInt32(controlKey),
                         settings.shortcut.modifiers & UInt32(shiftKey)])
        for mask in maskSet {
            var e:EventHotKeyRef?
            if RegisterEventHotKey(UInt32(kVK_Escape),UInt32(mask),EventHotKeyID(signature:0x4e454b4f,id:2),GetApplicationEventTarget(),0,&e)==noErr,let ref=e{escapeKeys.append(ref)}
        }
        if escapeKeys.count != maskSet.count{cancel("取消键冲突，未录音");return}
        // Snapshot the target concurrently with audio startup. No editor contents are logged.
        pipeline.prepare(serial,locate:{
            guard foreground() != nil else{throw Issue.target}
            return try TakeTarget<Destination>.locate()
        },failed:{ error in
            guard self.takes.serial==serial,self.held else{return}
            let issue=(error as? Issue) ?? .editor
            if issue.allowsLocalCapture {self.localOnly=issue}
            else {self.cancel(issue.rawValue)}
        })
        let input=Capture();capture=input
        do{try input.start()}catch{cancel("麦克风不可用");return}
        started=Date();hud.levels=Array(repeating:0,count:19);display("00:00",live:true)
        timer=Timer.scheduledTimer(withTimeInterval:0.05,repeats:true){[weak self] _ in
            guard let self=self,let input=self.capture else{return}
            let (level,t,speech)=input.meter()
            self.floating.mic.level=CGFloat(level)
            self.hud.levels.removeFirst();self.hud.levels.append(CGFloat(level))
            self.hud.localOnly = self.localOnly != nil
            self.hud.message=String(format:"%02d:%02d",Int(t)/60,Int(t)%60)
            if foreground()==nil{self.cancel("已离开 Codex，未发送")}
            else if t>=120 || Date().timeIntervalSince(self.started)>122{self.cancel("达到 2 分钟上限，未发送")}
            else if self.mode == .buttonTap {
                switch speech {
                case .finish: self.end()
                case .discard: self.cancel("没有检测到说话声，已取消")
                case .listen: break
                }
            }
        }
    }
    func reset(delivering:Bool=false)->Data?{
        takes.stop()
        if !delivering {pipeline.discard(takes.serial)}
        timer?.invalidate();timer=nil
        floating.mic.source=nil;floating.mic.level=0
        for e in escapeKeys{UnregisterEventHotKey(e)};escapeKeys.removeAll()
        let data=capture?.stop();capture=nil;return data
    }
    func cancel(_ reason:String){guard held else{return};_=reset();checkPermissions();display(reason)}
    func end(){
        guard held else{return}
        defer {checkPermissions()}
        let serial=takes.serial,epoch=activation
        guard let wav=reset(delivering:true) else{
            pipeline.discard(serial);display("未录到清晰声音，未发送");return
        }
        guard foreground() != nil else{
            pipeline.discard(serial);display("已离开 Codex，未发送");return
        }
        guard let id=inbox.add(wav) else{
            pipeline.discard(serial);display("已有 10 段待取，本段未保存");return
        }
        takes.enqueue()
        floating.mic.busy=true
        display("正在填入…")
        pipeline.deliver(serial){ snapshot in
            let result:Result<String,Error>=Result{
                guard let snapshot=snapshot else{throw Issue.editor}
                let target=try snapshot.get()
                guard DispatchQueue.main.sync(execute:{self.activation==epoch}) else{throw Issue.changed}
                return try self.writer.deliver(id,to:target,available:self.inbox.available)
            }
            DispatchQueue.main.async{
                let visible=self.takes.complete(serial)
                self.floating.mic.busy=self.sending
                self.checkPermissions()
                switch result{
                case .success(let message):
                    self.unsent=id;self.rescue.isHidden=false
                    if visible {self.display(message)}
                case .failure(let error):
                    let issue=(error as? Issue) ?? .editor
                    if issue.allowsRecovery {self.keepForManualSend(id,issue,visible:visible)}
                    else {self.inbox.forget(id);if visible {self.display(issue.rawValue)}}
                }
            }
        }
    }
}
// Explicit opt-in locator test. Never activate another window, focus, type or record.
let checkBlank=CommandLine.arguments.contains("--check-empty")
if CommandLine.arguments.contains("--check-composer") || checkBlank{
    guard AXIsProcessTrusted() else{print("当前诊断进程无辅助功能权限，已跳过。");exit(2)}
    do {
        let d=try Destination.locate(diagnostic:true)
        guard d.valid() else{throw Issue.changed}
        if checkBlank {
            // The read-only probe uses the same value check as a real take.
            // No field values, references or selection contents are printed.
            guard let value=d.value else{throw Issue.unreadable}
            guard d.valid() else{throw Issue.changed}
            guard value.isEmpty else{throw Issue.draft}
            print("✓ 识别为空输入框，未写入、录音或发送")
        } else {
            print("✓ 找到唯一的 Codex 输入框，未读取草稿或发送消息")
        }
        exit(0)
    }catch{
        print((error as? Issue)?.rawValue ?? "输入框诊断失败")
        exit(2)
    }
}
let app=NSApplication.shared
let delegate=Helper()
app.setActivationPolicy(.accessory)
app.delegate=delegate
app.run()
