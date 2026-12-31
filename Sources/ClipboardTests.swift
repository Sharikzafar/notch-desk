import Foundation
import AppKit
@main struct ClipboardTests {
    static func main() {
        // An isolated named test pasteboard, never the user's general clipboard.
        let board=NSPasteboard(name:NSPasteboard.Name("net.sharik.notchdesk.verification.0_3"))
        defer {board.clearContents()}
        board.clearContents()
        precondition(ClipboardBridge.read(board) == .empty)
        precondition(ClipboardBridge.write("Notch QA",to:board))
        precondition(ClipboardBridge.read(board) == .text("Notch QA"))
        board.clearContents()
        board.declareTypes([.string,NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")],owner:nil)
        board.setString("Synthetic private item",forType:.string)
        precondition(ClipboardBridge.read(board) == .privateItem)
        ClipboardBridge.write(String(repeating:"a",count:8001),to:board)
        precondition(ClipboardBridge.read(board) == .tooLong)
        print("PASS: isolated pasteboard write/read, empty, private-type rejection and size limit.")
    }
}
