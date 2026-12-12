import AppKit
import Carbon

// Only insert at the verified end of the current draft. A successful AX return
// alone doesn't mean a web editor has actually handled the edit.
enum Verification: Equatable {
    case empty, complete, partial, unknown
    static func read(_ value:String?, expected:String) -> Verification {
        guard let value=value else{return .unknown}
        if value.isEmpty{return .empty}
        return value==expected ? .complete : .partial
    }
}

struct PasteLease {
    private let board:NSPasteboard
    private let previous:[NSPasteboardItem]
    private let revision:Int
    private static let transient=NSPasteboard.PasteboardType("org.nspasteboard.TransientType")
    private static let concealed=NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    init?(_ text:String, on board:NSPasteboard = .general) {
        let original=board.changeCount
        var backup=[NSPasteboardItem]()
        var bytes=0
        for item in board.pasteboardItems ?? []{
            if item.types.contains(Self.concealed) || item.types.contains(Self.transient) {return nil}
            let copy=NSPasteboardItem()
            for type in item.types {
                guard let data=item.data(forType:type) else{return nil}
                bytes+=data.count
                guard bytes<=16*1024*1024,copy.setData(data,forType:type) else{return nil}
            }
            backup.append(copy)
        }
        let note=NSPasteboardItem()
        guard note.setString(text,forType:.string),note.setData(Data(),forType:Self.transient),
              note.setData(Data(),forType:Self.concealed),board.changeCount==original else{return nil}
        board.clearContents()
        guard board.writeObjects([note]) else{if !backup.isEmpty{board.writeObjects(backup)};return nil}
        self.board=board;previous=backup;revision=board.changeCount
    }
    var current:Bool{board.changeCount==revision}
    func restore(){
        guard current else{return}
        board.clearContents()
        if !previous.isEmpty{board.writeObjects(previous)}
    }
}

func deliverReference(_ text:String,after base:String="",read:()->String?,direct:()throws->Void,paste:()throws->Void,wait:()->Void)throws{
    func observe(_ attempts:Int)throws->Verification{
        var last=Verification.unknown
        for _ in 0..<attempts {
            wait()
            let value=read()
            if value==base {last = .empty}
            else if value=="" {throw Issue.draft}
            else {last=Verification.read(value,expected:base+text)}
            if last == .complete || last == .partial {return last}
        }
        return last
    }
    guard read()==base else{throw Issue.draft}
    try direct()
    switch try observe(10){
    case .complete:return
    case .partial:throw Issue.partial
    case .unknown:throw Issue.unreadable
    case .empty:break
    }
    guard read()==base else{throw Issue.draft}
    try paste()
    switch try observe(30){
    case .complete:return
    case .partial:throw Issue.partial
    case .unknown:throw Issue.unreadable
    case .empty:throw Issue.typing
    }
}

// The draft belongs to the user. Never persist it or rebuild it from IDs.
// AX receives only the new suffix, even with a selection or rich text.
enum VoiceDraft {
    struct Edit {
        let base:String
        let addition:String
        var result:String {base+addition}
    }
    static func plan(id:String,field:String?,available:(String)->Bool)throws->Edit {
        guard let field=field else{throw Issue.unreadable}
        guard id.utf8.count==32,id.utf8.allSatisfy({(48...57).contains($0) || (97...102).contains($0)}),
              available(id) else{throw Issue.expired}
        let ref="请听原声 "+id
        if field.contains(id) {return Edit(base:field,addition:"")}
        let separator=field.isEmpty || field.last?.isWhitespace==true ? "" : " "
        return Edit(base:field,addition:separator+ref)
    }
}
