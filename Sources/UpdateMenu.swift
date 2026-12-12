import AppKit

final class UpdateMenu:NSObject {
    private let feed=ReleaseFeed()
    private let defaults=UserDefaults.standard
    private let installed=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.0.0"
    private let manual=NSMenuItem(title:"检查更新…",action:#selector(check),keyEquivalent:"")
    private let auto=NSMenuItem(title:"每天自动检查更新",action:#selector(toggle),keyEquivalent:"")
    private var timer:Timer?
    private var running=false
    private var automatic:Bool {!defaults.bool(forKey:"disableUpdateChecks")}
    var canInstall:()->Bool={false}
    var freeze:()->Bool={false}
    var resume:()->Void={}
    var notify:(String)->Void={_ in}
    var offer:((String?)->Void)={_ in}
    private var version:String? {didSet{offer(version)}}
    private var label:String {version.map{"更新到 "+$0+"…"} ?? "检查更新…"}
    func install(in menu:NSMenu){
        manual.target=self;auto.target=self
        menu.addItem(manual);menu.addItem(auto)
        auto.state=automatic ? .on:.off
        timer=Timer.scheduledTimer(withTimeInterval:1800,repeats:true){[weak self] _ in self?.periodic()}
        DispatchQueue.main.asyncAfter(deadline:.now()+12){[weak self] in self?.periodic()}
        if let result=defaults.string(forKey:"upgradeResult"){
            defaults.removeObject(forKey:"upgradeResult")
            if result != installed {
                DispatchQueue.main.async{self.message("更新未完成","当前版本 "+self.installed+"。原有设置保留。请查看 ~/Library/Logs/Neko Voice/update.log。")}
            }else{notify("已更新到 "+installed)}
        }
    }
    private func periodic(){
        if UpdatePolicy.due(now:Date(),last:defaults.object(forKey:"lastSuccessfulCheck") as? Date,enabled:automatic){
            run(false)
        }
    }
    @objc func toggle(){
        defaults.set(automatic,forKey:"disableUpdateChecks")
        auto.state=automatic ? .on:.off
        if automatic {periodic()}
    }
    @objc func check(){run(true)}
    @discardableResult private func message(_ heading:String,_ body:String,confirm:Bool=false)->Bool {
        NSApp.activate(ignoringOtherApps:true)
        let alert=NSAlert()
        alert.messageText=heading;alert.informativeText=body
        alert.addButton(withTitle:confirm ? "下载并安装":"好")
        if confirm {alert.addButton(withTitle:"稍后").keyEquivalent="\u{1b}"}
        return alert.runModal() == .alertFirstButtonReturn
    }
    private func run(_ interactive:Bool){
        guard !running else{return}
        running=true
        manual.title="正在检查更新…"
        Task { @MainActor in
            defer {self.running=false;self.manual.title=self.label}
            var stage:URL?
            defer{if let stage=stage {try? FileManager.default.removeItem(at:stage)}}
            do{
                let release=try await self.feed.check(installed:self.installed)
                if !interactive && !self.automatic{return}
                self.defaults.set(Date(),forKey:"lastSuccessfulCheck")
                self.version=release?.version
                guard let release=release else{
                    if interactive {self.message("已是最新版本","本机版本 "+self.installed+"，没有更新的正式版。")}
                    return
                }
                guard interactive else{
                    self.notify("发现新版 "+release.version+" · 右键录音键更新")
                    return
                }
                guard self.canInstall() else{throw UpdateError.pending}
                guard self.message("更新 Neko Voice 到 "+release.version+"？",
                    "当前版本 "+self.installed+"。将从 GitHub 下载、验证并在本机编译，随后重启助手。保留快捷键和图标。临时签名可能需要重新授权。",confirm:true) else{return}
                guard self.canInstall() else{throw UpdateError.pending}
                self.manual.title="正在下载并验证…"
                self.notify("正在下载并验证 "+release.version)
                let temp=FileManager.default.temporaryDirectory.appendingPathComponent("neko-update-"+UUID().uuidString,isDirectory:true)
                try FileManager.default.createDirectory(at:temp,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
                stage=temp
                let root=try await self.feed.prepare(release,stage:temp)
                let log=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Neko Voice",isDirectory:true)
                try FileManager.default.createDirectory(at:log,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
                let logFile=log.appendingPathComponent("update.log")
                try Data().write(to:logFile,options:.atomic)
                let output=try FileHandle(forWritingTo:logFile)
                let child=Process()
                child.executableURL=URL(fileURLWithPath:"/bin/bash")
                child.currentDirectoryURL=root
                child.arguments=["scripts/upgrade.sh",String(getpid()),release.version]
                child.standardInput=FileHandle.nullDevice
                child.standardOutput=output;child.standardError=output
                // Check again after all network and disk work. From this
                // point on the main thread accepts no further recordings.
                guard self.canInstall(),self.freeze() else{throw UpdateError.pending}
                self.defaults.set(release.version,forKey:"upgradeResult")
                self.defaults.synchronize()
                do{try child.run()}catch{
                    self.defaults.removeObject(forKey:"upgradeResult")
                    self.resume()
                    throw error
                }
                stage=nil
                NSApp.terminate(nil)
            }catch{
                if interactive {
                    self.message("未更新，保留当前版本",(error as? UpdateError)?.rawValue ?? "请检查网络与本机可用空间，稍后再试。")
                }
            }
        }
    }
}
