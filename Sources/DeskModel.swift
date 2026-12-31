import Foundation

struct FocusTimer {
    private(set) var duration: Int = 25 * 60
    private(set) var remaining: Int = 25 * 60
    private(set) var endsAt: Date?
    var running: Bool { endsAt != nil }
    var completed: Bool { remaining == 0 && !running }
    mutating func preset(minutes: Int) {
        duration = max(1, minutes) * 60
        reset()
    }
    mutating func start(now: Date = Date()) {
        if remaining == 0 { remaining = duration }
        if !running { endsAt = now.addingTimeInterval(Double(remaining)) }
    }
    mutating func tick(now: Date = Date()) {
        guard let end = endsAt else { return }
        remaining = max(0, Int(ceil(end.timeIntervalSince(now))))
        if remaining == 0 { endsAt = nil }
    }
    mutating func pause(now: Date = Date()) { tick(now: now); endsAt = nil }
    mutating func reset() { endsAt = nil; remaining = duration }
    var display: String { String(format: "%02d:%02d", remaining / 60, remaining % 60) }
}
struct ClipShelf {
    private(set) var items: [String] = []
    mutating func capture(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              text.count <= 8_000 else { return }
        items.removeAll { $0 == text }
        items.insert(text, at: 0)
        if items.count > 5 { items = Array(items.prefix(5)) }
    }
    mutating func clear() { items = [] }
}
