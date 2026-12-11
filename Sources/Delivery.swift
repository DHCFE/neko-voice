import AppKit
import Carbon

// Only insert into an empty editor or at the verified end of our own draft. A successful AX return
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

// A saved draft is a receipt for our own successful insert, not a pattern
// match. Text copied from another conversation grants no append permission.
struct VoiceDraft {
    let ids:[String]
    var text:String {ids.map{"请听原声 "+$0}.joined(separator:" ")}
    struct Edit {
        let draft:VoiceDraft
        let base:String
        let addition:String
        let autoSubmit:Bool
    }

    static func plan(id:String,source:RecordingSource,initiallyEmpty:Bool,
                     field:String?,previous:VoiceDraft?,available:(String)->Bool)throws->Edit {
        guard let field=field else{throw Issue.unreadable}
        guard available(id) else{throw Issue.expired}
        let next=VoiceDraft(ids:[id])
        if field.isEmpty {
            return Edit(draft:next,base:"",addition:next.text,
                        autoSubmit:source.sendsAutomatically && initiallyEmpty)
        }
        guard let previous=previous,previous.text==field,!previous.ids.contains(id) else{throw Issue.draft}
        guard previous.ids.allSatisfy(available) else{throw Issue.draft}
        return Edit(draft:VoiceDraft(ids:previous.ids+[id]),base:field,addition:" "+next.text,autoSubmit:false)
    }
}
