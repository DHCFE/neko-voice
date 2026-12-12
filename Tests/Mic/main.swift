import AppKit

// Exercise the actual view with local events, without opening a window,
// sending system input, starting a microphone or touching another app.
let app=NSApplication.shared
app.setActivationPolicy(.prohibited)
let panel=MicPanel()
let mic=panel.mic
precondition(!panel.canBecomeKey && !panel.canBecomeMain && !mic.acceptsFirstResponder)
precondition(panel.styleMask.contains(.nonactivatingPanel))
var events=[String]()
mic.start={mode in
    precondition(!mode.sendsAutomatically)
    events.append(mode == .buttonTap ? "tap" : "hold")
    mic.source=mode
}
mic.tap={
    if mic.source == .buttonTap {events.append("stop");mic.source=nil}
    else {events.append("latch");mic.source = .buttonTap}
}
mic.release={events.append("release");mic.source=nil}
func event(_ down:Bool,_ timestamp:TimeInterval)->NSEvent {
    NSEvent.mouseEvent(with:down ? .leftMouseDown:.leftMouseUp,location:.zero,
        modifierFlags:[],timestamp:timestamp,windowNumber:0,context:nil,eventNumber:0,clickCount:1,pressure:1)!
}
func press(_ duration:TimeInterval) {
    mic.mouseDown(with:event(true,1))
    RunLoop.main.run(until:Date(timeIntervalSinceNow:duration))
    mic.mouseUp(with:event(false,1+duration))
}
press(0.01);press(0.01)
precondition(events == ["tap","stop"])
events=[]
press(0.19);press(0.01)
precondition(events == ["hold","latch","stop"])
events=[]
press(0.44)
precondition(events == ["hold","release"])
events=[]
mic.source = .shortcut
press(0.01)
precondition(events.isEmpty)
mic.source=nil;mic.busy=true
press(0.01);press(0.01)
press(0.45)
precondition(events==["tap","stop","hold","release"])
print("PASS · nonactivating panel, tap, latch, second click, hold, immediate next tap and hold during delivery, shortcut isolation")
events=[]
precondition(mic.toolTip?.contains("手动发")==true)
mic.style = .cat
precondition(mic.toolTip?.contains("手动发")==true)
press(0.01);press(0.01);press(0.44)
precondition(events==["tap","stop","hold","release"])
precondition(mic.hitTest(NSPoint(x:12,y:12))===mic)
precondition(mic.hitTest(.zero)==nil)
precondition(MicSurface.preview(.cat).tiffRepresentation != MicSurface.preview(.green).tiffRepresentation)
print("PASS · cat recorder tap, stop, hold, hit area and distinct setup previews")
