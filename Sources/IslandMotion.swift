import Foundation
struct IslandMotion {
    static func eased(_ value: Double) -> Double {
        let t = min(1, max(0, value))
        if t == 0 || t == 1 { return t }
        // Critically damped, normalized to end exactly at 1. No overshoot.
        let k = 7.5
        return (1 - (1 + k*t) * exp(-k*t)) / (1 - (1 + k) * exp(-k))
    }
    static func interpolate(from: Double, to: Double, time: Double) -> Double {
        from + (to-from)*eased(time)
    }
    static func blend(_ x: Double, _ start: Double, _ end: Double) -> Double {
        let t = min(1, max(0, (x-start)/(end-start)))
        return t*t*(3-2*t)
    }
}
