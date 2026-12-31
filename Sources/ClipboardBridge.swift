import AppKit
enum ClipboardRead: Equatable { case text(String), empty, privateItem, tooLong }
enum ClipboardBridge {
    static func read(_ board:NSPasteboard) -> ClipboardRead {
        let blocked = (board.types ?? []).contains { type in
            let value = type.rawValue.lowercased()
            return value.contains("concealed") || value.contains("transient") || value.contains("onepassword") || value.contains("passwordmanager")
        }
        guard !blocked else{return .privateItem}
        guard let text=board.string(forType:.string),!text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else{return .empty}
        guard text.count<=8_000 else{return .tooLong}
        return .text(text)
    }
    @discardableResult static func write(_ text:String,to board:NSPasteboard)->Bool {
        board.clearContents()
        return board.setString(text,forType:.string)
    }
}
