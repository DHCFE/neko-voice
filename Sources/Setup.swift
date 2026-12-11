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
    @Published var hasReference = false
    var ready: Bool { microphone == .authorized && accessibility && (!conflict || showMic) }
    var grantMic: () -> Void = {}
    var grantAX: () -> Void = {}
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
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64,height: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text("原声").font(.system(size: 24,weight: .semibold))
                    Text(state.ready ? "悬浮麦克风填入，快捷键发送。" : "在 Codex 里，用声音发消息。")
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
                    Button("在访达中显示原声",action:state.reveal)
                    Divider()
                    Button("退出原声",action:state.quit)
                } label: { Image(systemName:"ellipsis.circle") }
                    .menuStyle(.borderlessButton).fixedSize().accessibilityLabel("更改快捷键与更多操作")
            }
            HStack(spacing: 7) {
                ForEach(state.shortcut.keys,id: \.self) { key in
                    Text(key).font(.system(size:14,weight:.medium))
                        .frame(minWidth:key=="空格" ? 92 : 72).padding(.horizontal,6).frame(height:34)
                        .background(RoundedRectangle(cornerRadius:7).fill(Color(nsColor:.controlBackgroundColor))
                            .shadow(color:.black.opacity(0.13),radius:0.6,y:1.5))
                        .overlay(RoundedRectangle(cornerRadius:7).strokeBorder(.primary.opacity(0.12)))
                }
            }
            .frame(maxWidth:.infinity).padding(.vertical,16)
            .background(.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:12))
            .accessibilityElement(children:.ignore).accessibilityLabel(state.shortcut.title)
            .padding(.vertical,20)
            if state.shortcut != state.preferred {
                Text("首选键已占用，当前使用 "+state.shortcut.title+"。")
                    .foregroundColor(.orange).font(.callout).padding(.bottom,12)
            }
            HStack {
                Text("在 Codex 旁显示悬浮麦克风").font(.headline)
                Spacer()
                Toggle("显示悬浮麦克风",isOn:Binding(get:{state.showMic},set:state.changeMic))
                    .labelsHidden().toggleStyle(.switch).controlSize(.small)
            }.padding(.bottom,16)
            row("mic","麦克风",restricted ? "此 Mac 限制了麦克风访问" : "按键或点悬浮麦克风后录音",mic,
                state.requesting ? "等待确认" : state.microphone == .notDetermined ? "允许" : "去设置",
                state.grantMic,disabled:state.requesting || restricted)
            Divider().padding(.vertical,13)
            row("accessibility","辅助功能","定位输入框并写入录音编号",state.accessibility,
                "去设置",state.grantAX)
            if !state.accessibility {
                VStack(alignment:.leading,spacing:5){
                    Text("请在系统设置中开启 Neko Voice。列表里没有它时，点加号添加此版本。")
                    Button("在访达中显示此版本",action:state.reveal).buttonStyle(.link).foregroundStyle(Color.accentColor)
                }.font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true).padding(.top,14)
            }
            if state.conflict {
                Text("快捷键已被占用。请在右上角菜单换一个组合。")
                    .foregroundColor(.orange).padding(.top,12)
            }
            Divider().padding(.vertical,16)
            Text(state.ready ? "轻点麦克风或按住说话，可以连录几段再一起发送。按 Esc 只取消当前这段。" :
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
        .padding(.horizontal,26).padding(.bottom,24).padding(.top,4).frame(width:434).background(Color(nsColor:.windowBackgroundColor))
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
