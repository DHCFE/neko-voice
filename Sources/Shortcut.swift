import Carbon

enum VoiceShortcut: String, CaseIterable {
    case controlSpace, optionSpace, legacy

    var modifiers: UInt32 {
        switch self {
        case .controlSpace: return UInt32(controlKey)
        case .optionSpace: return UInt32(optionKey)
        case .legacy: return UInt32(controlKey | shiftKey)
        }
    }

    var keys: [String] {
        switch self {
        case .controlSpace: return ["⌃  Control","空格"]
        case .optionSpace: return ["⌥  Option","空格"]
        case .legacy: return ["⌃  Control","⇧  Shift","空格"]
        }
    }

    var title: String {
        switch self {
        case .controlSpace: return "Control + 空格"
        case .optionSpace: return "Option + 空格"
        case .legacy: return "Control + Shift + 空格"
        }
    }

    // Register a single combo. Never alter keyboard preferences or monitor general typing.
    func choose(_ register: (VoiceShortcut) -> Bool) -> VoiceShortcut? {
        if register(self) { return self }
        let alternate:VoiceShortcut = self == .optionSpace ? .controlSpace : .optionSpace
        return register(alternate) ? alternate : nil
    }
}
