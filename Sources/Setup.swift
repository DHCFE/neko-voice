import AppKit
import SwiftUI
import AVFoundation

// A real window for Macs where the menu item is hidden by the camera housing.
final class SetupState: ObservableObject {
    @Published var microphone: AVAuthorizationStatus = .notDetermined
    @Published var accessibility = false
    @Published var requesting = false
    @Published var conflict = false
    @Published var preferred = VoiceShortcut(rawValue: UserDefaults.standard.string(forKey:"shortcut") ?? "") ?? .controlSpace
    @Published var active: VoiceShortcut?
    var shortcut: VoiceShortcut { active ?? preferred }
    var changeShortcut: (VoiceShortcut) -> Void = { _ in }
    @Published var showMic = !UserDefaults.standard.bool(forKey:"hideFloatingMic")
    var changeMic: (Bool) -> Void = {_ in}
    @Published var style=FloatingStyle(rawValue:UserDefaults.standard.string(forKey:"floatingStyle") ?? "") ?? .green
    var selectStyle:(FloatingStyle)->Void={_ in}
    @Published var hasReference = false
    var ready: Bool { microphone == .authorized && accessibility && (!conflict || showMic) }
    var grantMic: () -> Void = {}
    var grantAX: () -> Void = {}
    @Published var updateTitle="检查更新…"
    var checkUpdates:()->Void={}
    var reveal: () -> Void = {}
    var finish: () -> Void = {}
    var rescue: () -> Void = {}
    var quit: () -> Void = {}
}

struct SetupView: View {
    @ObservedObject var state: SetupState
    private var mic: Bool { state.microphone == .authorized }
    private var restricted: Bool { state.microphone == .restricted }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                Image(nsImage: MicSurface.preview(state.style)).resizable().frame(width: 52,height: 52).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("在 Codex 里说话").font(.system(size: 22,weight: .semibold))
                    Text("每段追加到文字后，最后由你点发送。")
                        .font(.body).foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Picker("按住说话",selection:Binding(get:{state.preferred},set:state.changeShortcut)) {
                        ForEach(VoiceShortcut.allCases,id:\.self){ choice in
                            Text(choice.title).tag(choice)
                        }
                    }.pickerStyle(.inline)
                    Divider()
                    Button(state.updateTitle,action:state.checkUpdates)
                    Button("在访达中显示原声",action:state.reveal)
                    Divider()
                    Button("退出原声",action:state.quit)
                } label: { Image(systemName:"ellipsis.circle") }
                    .menuStyle(.borderlessButton).fixedSize().accessibilityLabel("更改快捷键与更多操作")
            }
            HStack(spacing:8) {
                VStack(alignment:.leading,spacing:3) {
                    Text("按住快捷键").font(.headline)
                    Text("松开填入草稿").foregroundStyle(.secondary).font(.callout)
                }
                Spacer()
                ForEach(state.shortcut.keys,id: \.self) { key in
                    Text(key).font(.system(size:13,weight:.medium))
                        .frame(minWidth:key=="空格" ? 64:55).padding(.horizontal,7).frame(height:31)
                        .background(RoundedRectangle(cornerRadius:7).fill(Color(nsColor:.controlBackgroundColor))
                            .shadow(color:.black.opacity(0.16),radius:0.7,y:2))
                        .overlay(RoundedRectangle(cornerRadius:7).strokeBorder(.primary.opacity(0.12)))
                }
            }.padding(14)
            .background(.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:12))
            .accessibilityElement(children:.ignore).accessibilityLabel("按住"+state.shortcut.title+"说话，松开填入")
            .padding(.vertical,16)
            if state.shortcut != state.preferred {
                Text("首选键已占用，当前使用 "+state.shortcut.title+"。")
                    .foregroundColor(.orange).font(.callout).padding(.bottom,12)
            }
            HStack {
                Text("点桌面录音键").font(.headline)
                Spacer()
                Toggle("在 Codex 中显示",isOn:Binding(get:{state.showMic},set:state.changeMic))
                    .toggleStyle(.switch).controlSize(.small)
            }.padding(.bottom,9)
            HStack(spacing:12) {
                choice(.green)
                choice(.cat)
            }
            Text("按住说话，松开填入草稿。也可轻点开始，再点一次或停顿约两秒结束。")
                .foregroundStyle(.secondary).font(.callout).fixedSize(horizontal:false,vertical:true)
                .padding(.top,9).padding(.bottom,14)
            Divider().padding(.bottom,12)
            row("mic","麦克风",restricted ? "此 Mac 限制了麦克风访问" : "按键或点图标后开始录音",mic,
                state.requesting ? "等待确认" : state.microphone == .notDetermined ? "允许" : "去设置",
                state.grantMic,disabled:state.requesting || restricted)
            Divider().padding(.vertical,13)
            row("accessibility","辅助功能","核对输入框，在末尾填入录音编号",state.accessibility,
                "去设置",state.grantAX)
            if !state.accessibility {
                VStack(alignment:.leading,spacing:5){
                    Text("请在系统设置中开启 Neko Voice。列表里没有它时，点加号添加此版本。")
                    Button(state.updateTitle,action:state.checkUpdates)
                    Button("在访达中显示此版本",action:state.reveal).buttonStyle(.link).foregroundStyle(Color.accentColor)
                }.font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true).padding(.top,14)
            }
            if state.conflict {
                Text("快捷键已被占用。请在右上角菜单换一个组合。")
                    .foregroundColor(.orange).padding(.top,12)
            }
            Divider().padding(.vertical,16)
            Text(state.ready ? "可连续录 10 段。请在首段录完后 10 分钟内发送。Esc 取消当前录音。" :
                    "录音暂存在本机内存。发送后，当前对话可读取原声，音频可能保留在会话历史中。")
                .font(.callout).foregroundStyle(.secondary).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
            HStack {
                if state.hasReference {
                    Button("复制待取的录音编号",action:state.rescue).buttonStyle(.link)
                }
                Spacer()
                if state.ready {
                    Button("前往 Codex",action:state.finish).buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("稍后设置"){ NSApp.keyWindow?.close() }.keyboardShortcut(.cancelAction)
                }
            }.controlSize(.large).padding(.top,16)
        }
        .padding(.horizontal,26).padding(.bottom,24).padding(.top,4).frame(width:472).background(Color(nsColor:.windowBackgroundColor))
    }
    func choice(_ style:FloatingStyle)->some View {
        let chosen=state.showMic && state.style==style
        let tint=Color(red:0.09,green:0.52,blue:0.42)
        return Button { state.selectStyle(style) } label: {
            HStack(spacing:8) {
                Image(nsImage:MicSurface.preview(style)).resizable().frame(width:60,height:60)
                VStack(alignment:.leading,spacing:5){
                    Text(style.title).font(.headline)
                    Text(style.action).font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength:0)
            }.padding(.horizontal,9).frame(maxWidth:.infinity,minHeight:86)
             .background(chosen ? tint.opacity(0.09):Color(nsColor:.controlBackgroundColor),in:RoundedRectangle(cornerRadius:14))
             .overlay(RoundedRectangle(cornerRadius:14).strokeBorder(chosen ? tint:.primary.opacity(0.12),lineWidth:chosen ? 2:1))
             .overlay(alignment:.topTrailing){
                 Image(systemName:chosen ? "checkmark.circle.fill":"circle")
                    .foregroundStyle(chosen ? tint:.secondary.opacity(0.45)).padding(8)
             }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(style.title+"，"+style.action)
            .accessibilityAddTraits(chosen ? .isSelected:[])
    }
    func row(_ symbol:String,_ name:String,_ detail:String,_ granted:Bool,_ caption:String,
             _ action:@escaping ()->Void,disabled:Bool=false)->some View {
        HStack(spacing:12){
            Image(systemName:symbol).font(.system(size:18)).frame(width:26).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:3){
                Text(name).font(.headline)
                Text(detail).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if granted {
                Label("已允许",systemImage:"checkmark.circle.fill")
                    .font(.callout).foregroundStyle(.green)
            } else {
                Button(caption,action:action).disabled(disabled).accessibilityLabel(caption+name)
            }
        }
    }
}

func setupWindow(_ state:SetupState) -> NSWindow {
    let controller=NSHostingController(rootView:SetupView(state:state))
    controller.sizingOptions=[.preferredContentSize]
    let window=NSWindow(contentViewController:controller)
    window.styleMask=[.titled,.closable]
    window.title="原声 · Neko Voice"
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent=true
    window.isReleasedWhenClosed=false
    window.setContentSize(controller.view.fittingSize)
    window.center()
    return window
}
