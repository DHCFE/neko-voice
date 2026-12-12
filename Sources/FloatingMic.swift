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
    var style:FloatingStyle = .green {didSet{updateLabel()}}
    var source:RecordingSource? {didSet{updateLabel()}}
    private func updateLabel(){
        needsDisplay=true
        let gesture=source == .buttonTap ? "再点一次结束" : "按住说话，轻点免手持，拖动移位"
        let text=style.title+" · "+gesture+" · "+(source == .shortcut ? "松开填入":style.action)
        toolTip=text;setAccessibilityLabel(text)
    }
    static func preview(_ style:FloatingStyle)->NSImage {
        NSImage(size:NSSize(width:64,height:64),flipped:false){ rect in
            let face=MicSurface(frame:rect)
            face.style=style
            face.draw(rect)
            return true
        }
    }
    var busy=false {didSet{needsDisplay=true}}
    var level:CGFloat=0 {didSet{needsDisplay=true}}
    override func hitTest(_ point:NSPoint)->NSView?{
        if style == .cat {return bounds.insetBy(dx:3,dy:3).contains(point) ? self:nil}
        return hypot(point.x-bounds.midX,point.y-bounds.midY)<=27 ? self : nil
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
        if style == .cat {drawCat(live:live,latched:latched);return}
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

// The same small sprite is used on the desktop and on the setup card.
// It only redraws on interaction and audio frames. There is no idle timer.
private extension MicSurface {
    func drawCat(live:Bool,latched:Bool) {
        let ink=NSColor(srgbRed:0.19,green:0.14,blue:0.23,alpha:1)
        let cream=NSColor(srgbRed:1,green:0.957,blue:0.816,alpha:1)
        let orange=NSColor(srgbRed:1,green:0.33,blue:0.14,alpha:1)
        let palette:[Character:NSColor]=["x":ink,"w":cream,
            "s":NSColor(srgbRed:0.95,green:0.68,blue:0.52,alpha:1),
            "p":NSColor(srgbRed:1,green:0.51,blue:0.58,alpha:1),
            "h":NSColor(srgbRed:0.41,green:0.34,blue:0.53,alpha:1),
            "b":NSColor(srgbRed:0.46,green:0.92,blue:0.85,alpha:1)]
        func box(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat,_ color:NSColor) {
            color.setFill()
            NSBezierPath(roundedRect:NSRect(x:x,y:y,width:w,height:h),xRadius:r,yRadius:r).fill()
        }
        let still=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let bob:CGFloat = still ? 0 : (press != nil ? -2 : (over ? 2:0)) + (live && level>0.12 ? 1:0)
        let eyes=over || live ? ".xbhxwwwxxxwwwwwwwxxxwwwxhbx." : ".xbhxwwwwxwwwwwwwwwxwwwwxhbx."
        let rows=[
            "..........xxxxxxxxx..........",
            ".....xx.xxhhhhhhhhhxx.xx.....",
            ".....xxxhhxxxxxxxxxhhxxx.....",
            "....xwwxx...........xxwwx....",
            "....xwswwxxxxxxxxxxxwwswx....",
            "....xwpwwwswwwwwwwswwwpwx....",
            "....xwwwwwwwwwwwwwwwwwwwx....",
            "...xwwwwwwwwwwwwwwwwwwwwwx...",
            "..xxxwwwwwwwwwwwwwwwwwwwxxx..",
            ".xhhxwwwwxwwwwwwwwwxwwwwxhhx.",
            eyes,
            over || live ? ".xbhxwwwwwwwwwwwwwwwwwwwxhbx." : eyes,
            ".xbhxwwppwwwxwxwxwwwppwwxhbx.",
            ".xhhxswwwwwwwxwxwwwwwwwsxhhx.",
            "..xxxsswwwwwwwwwwwwwwwssxxx..",
            ".....xxsssssssssssssssxx.....",
            ".......xxxxxxxxxxxxxxx......."]
        NSGraphicsContext.saveGraphicsState()
        let shadow=NSShadow()
        shadow.shadowOffset=NSSize(width:0,height:-2);shadow.shadowBlurRadius=3
        shadow.shadowColor=NSColor.black.withAlphaComponent(0.27);shadow.set()
        box(7,5,50,27,6,ink)
        NSGraphicsContext.restoreGraphicsState()
        for (j,row) in rows.enumerated(){
            for (i,pixel) in row.enumerated(){
                if let c=palette[pixel] {box(CGFloat(3+2*i),CGFloat(58-2*j)+bob,2,2,0,c)}
            }
        }
        box(7,5,50,27,6,ink);box(9,7,46,23,4,.white)
        box(9,7,46,21,3,NSColor(white:0.89,alpha:1))
        box(11,11,42,15,3,ink)
        for x:CGFloat in [19,45] {
            box(x-5,13.5,10,10,5,cream);box(x-2.5,16,5,5,2.5,ink)
        }
        if live || busy {
            for i in 0..<3 {
                let h:CGFloat=live ? CGFloat(4+i%2*3)+(still ? 0:min(5,sqrt(level)*11)):2
                box(27+CGFloat(i)*4,18.5-h/2,2,h,1,live ? orange:cream)
            }
        } else {
            box(29,15.5,6,6,3,orange)
        }
        box(14,8,36,2,1,live ? .systemRed:orange)
        for x:CGFloat in [15,39] {
            box(x-2,25,14,7,3,ink);box(x,27,10,5,2,cream)
        }
        if latched {
            box(45,22,16,16,8,.white);box(46.5,23.5,13,13,6.5,.systemRed)
            box(50,27,6,6,1,.white)
        }
    }
}
