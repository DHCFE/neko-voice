import AppKit

final class MicPanel:NSPanel {
    override var canBecomeKey:Bool {false}
    override var canBecomeMain:Bool {false}

    let mic=MicSurface(frame:NSRect(x:0,y:0,width:64,height:64))
    init(){
        super.init(contentRect:mic.frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        backgroundColor = .clear
        isOpaque=false
        hasShadow=false
        level = .floating
        isFloatingPanel=true
        becomesKeyOnlyIfNeeded=true
        hidesOnDeactivate=false
        isReleasedWhenClosed=false
        collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        contentView=mic
        restore()
    }
    func restore(){
        guard let screen=NSScreen.main else{return}
        let visible=screen.visibleFrame
        var origin=NSPoint(x:visible.maxX-frame.width-16,y:visible.minY+146)
        if let saved=UserDefaults.standard.string(forKey:"floatingOrigin"){
            let candidate=NSPointFromString(saved)
            if NSScreen.screens.contains(where:{$0.visibleFrame.contains(NSRect(origin:candidate,size:frame.size))}){
                origin=candidate
            }
        }
        setFrameOrigin(origin)
    }
    func moveNear(_ origin:NSPoint){
        let cursor=NSEvent.mouseLocation
        guard let screen=NSScreen.screens.first(where:{$0.frame.contains(cursor)}) ?? screen ?? NSScreen.main else{return}
        let rect=screen.visibleFrame
        setFrameOrigin(NSPoint(x:min(max(origin.x,rect.minX),rect.maxX-frame.width),
                               y:min(max(origin.y,rect.minY),rect.maxY-frame.height)))
    }
}

final class MicSurface:NSView {
    var start:(RecordingSource)->Void={_ in}
    var release:()->Void={}
    var tap:()->Void={}
    var abandon:()->Void={}
    var options:()->NSMenu?={nil}
    private var press:TimeInterval?
    private var anchor=NSPoint.zero,origin=NSPoint.zero
    private var dragging=false,began=false,stopOnUp=false
    private var arm:Timer?
    private var over=false
    var source:RecordingSource? {didSet{
        needsDisplay=true
        let text = source == .buttonTap ? "再点一次结束 · 只填入，不发送" : "原声 · 按住说话，轻点免手持，拖动移位"
        toolTip=text;setAccessibilityLabel(text)
    }}
    var busy=false {didSet{needsDisplay=true}}
    var level:CGFloat=0 {didSet{needsDisplay=true}}
    override func hitTest(_ point:NSPoint)->NSView?{
        hypot(point.x-bounds.midX,point.y-bounds.midY)<=27 ? self : nil
    }
    override var acceptsFirstResponder:Bool {false}
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    override var needsPanelToBecomeKey:Bool {false}
    override func isAccessibilityElement()->Bool{true}
    override func accessibilityRole()->NSAccessibility.Role?{.button}
    override func accessibilityPerformPress()->Bool{tap();return true}
    override func updateTrackingAreas(){
        super.updateTrackingAreas()
        for t in trackingAreas {removeTrackingArea(t)}
        addTrackingArea(NSTrackingArea(rect:.zero,options:[.mouseEnteredAndExited,.activeAlways,.inVisibleRect],owner:self,userInfo:nil))
    }
    override func mouseEntered(with event:NSEvent){over=true;needsDisplay=true}
    override func mouseExited(with event:NSEvent){over=false;needsDisplay=true}
    override func rightMouseDown(with event:NSEvent){
        guard source==nil,!busy,let menu=options() else{return}
        NSMenu.popUpContextMenu(menu,with:event,for:self)
    }
    func resetPointer(){
        arm?.invalidate();arm=nil;press=nil
        dragging=false;began=false;stopOnUp=false;needsDisplay=true
    }
    override func mouseDown(with event:NSEvent){
        resetPointer()
        guard source != .shortcut,let win=window else{return}
        if event.modifierFlags.contains(.control){rightMouseDown(with:event);return}
        press=event.timestamp
        anchor=NSEvent.mouseLocation;origin=win.frame.origin
        stopOnUp = source == .buttonTap
        if stopOnUp {return}
        // A short grace period lets a drag move the control without starting a take.
        let t=Timer(timeInterval:0.095,repeats:false){ [weak self] _ in
            guard let self=self,self.press != nil,!self.dragging else{return}
            self.began=true
            self.start(.buttonHold)
        }
        arm=t;RunLoop.main.add(t,forMode:.common)
    }
    override func mouseDragged(with event:NSEvent){
        guard press != nil,!stopOnUp else{return}
        let p=NSEvent.mouseLocation,dx=p.x-anchor.x,dy=p.y-anchor.y
        guard dragging || hypot(dx,dy)>8 else{return}
        if !dragging {
            dragging=true;arm?.invalidate()
            if began {abandon()}
        }
        (window as? MicPanel)?.moveNear(NSPoint(x:origin.x+dx,y:origin.y+dy))
    }
    override func mouseUp(with event:NSEvent){
        guard let time=press else{return}
        defer{resetPointer()}
        arm?.invalidate()
        if dragging {
            if let pos=window?.frame.origin{UserDefaults.standard.set(NSStringFromPoint(pos),forKey:"floatingOrigin")}
            return
        }
        if stopOnUp {
            if source == .buttonTap {tap()}
            return
        }
        let mode=RecordingSource.afterMouseUp(duration:event.timestamp-time,dragged:dragging)
        if !began && source==nil {start(.buttonTap)}
        else if source == .buttonHold {
            if mode == .buttonTap {tap()} else {release()}
        }
    }
    override func draw(_ dirtyRect:NSRect) {
        let live=source != nil, latched=source == .buttonTap
        let size:CGFloat = (press != nil && !dragging) ? 43 : (over || live ? 51 : 47)
        let circle=NSRect(x:32-size/2,y:32-size/2,width:size,height:size)
        let dark=NSColor(srgbRed:0.055,green:0.205,blue:0.18,alpha:1)
        let accent=NSColor(srgbRed:0.99,green:0.36,blue:0.18,alpha:1)
        if live {
            let spread = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 4 : min(6,2+sqrt(level)*8)
            accent.withAlphaComponent(0.3).setFill()
            NSBezierPath(ovalIn:circle.insetBy(dx:-spread,dy:-spread)).fill()
        }
        NSGraphicsContext.saveGraphicsState()
        let shadow=NSShadow();shadow.shadowOffset=NSSize(width:0,height:-2)
        shadow.shadowColor=NSColor.black.withAlphaComponent(0.25);shadow.shadowBlurRadius=4;shadow.set()
        NSColor(white:1,alpha:0.96).setFill();NSBezierPath(ovalIn:circle).fill()
        NSGraphicsContext.restoreGraphicsState()
        let face=NSBezierPath(ovalIn:circle.insetBy(dx:2,dy:2))
        let top=live ? accent : NSColor(srgbRed:0.10,green:0.38,blue:0.32,alpha:1)
        NSGradient(starting:top,ending:live ? .systemRed : dark)?.draw(in:face,angle:-90)
        NSColor.white.setFill()
        if latched || (busy && !live) {
            if latched { NSBezierPath(roundedRect:NSRect(x:24.5,y:24.5,width:15,height:15),xRadius:4,yRadius:4).fill() }
            else {for x in [24,32,40] {NSBezierPath(ovalIn:NSRect(x:x-2,y:30,width:4,height:4)).fill()}}
        } else if live {
            for (i,factor) in [0.35,0.7,1.0,0.65,0.4].enumerated(){
                let h=4+factor*min(21,5+sqrt(level)*32)
                NSBezierPath(roundedRect:NSRect(x:20.5+CGFloat(i)*5,y:32-h/2,width:3,height:h),xRadius:1.5,yRadius:1.5).fill()
            }
        } else {
            NSBezierPath(roundedRect:NSRect(x:27,y:29,width:10,height:16),xRadius:5,yRadius:5).fill()
            let stem=NSBezierPath()
            stem.move(to:NSPoint(x:23,y:34));stem.line(to:NSPoint(x:23,y:33))
            stem.appendArc(withCenter:NSPoint(x:32,y:33),radius:9,startAngle:180,endAngle:360)
            stem.line(to:NSPoint(x:41,y:34))
            stem.move(to:NSPoint(x:32,y:24));stem.line(to:NSPoint(x:32,y:20))
            stem.move(to:NSPoint(x:28,y:20));stem.line(to:NSPoint(x:36,y:20))
            stem.lineCapStyle = .round;stem.lineWidth=2.2;NSColor.white.setStroke();stem.stroke()
        }
    }
}
