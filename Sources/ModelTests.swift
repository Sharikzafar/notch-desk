import Foundation
@main struct Tests {
    static func main() {
        let zero=Date(timeIntervalSince1970:1000)
        var timer=FocusTimer();precondition(timer.display=="25:00")
        timer.start(now:zero);timer.tick(now:zero.addingTimeInterval(31));precondition(timer.remaining==1469 && timer.running)
        timer.pause(now:zero.addingTimeInterval(31));timer.tick(now:zero.addingTimeInterval(100));precondition(timer.remaining==1469 && !timer.running)
        timer.preset(minutes:5);timer.start(now:zero);timer.tick(now:zero.addingTimeInterval(300));precondition(timer.completed)
        timer.reset();precondition(timer.display=="05:00")
        var shelf=ClipShelf();for i in 0..<7{shelf.capture("item \(i)")}
        precondition(shelf.items.count==5 && shelf.items.first=="item 6")
        shelf.capture("item 3");precondition(shelf.items.first=="item 3" && shelf.items.count==5)
        shelf.capture("  ");precondition(shelf.items.count==5);shelf.clear();precondition(shelf.items.isEmpty)
        let values=(0...120).map{IslandMotion.eased(Double($0)/120)}
        precondition(values.first==0 && values.last==1)
        for i in 1..<values.count {precondition(values[i]>=values[i-1] && values[i]<=1)}
        precondition(IslandMotion.interpolate(from:0.4,to:1,time:0)==0.4)
        precondition(IslandMotion.interpolate(from:0.4,to:1,time:1)==1)
        precondition(IslandMotion.interpolate(from:1,to:0,time:1)==0)
        precondition(IslandMotion.blend(0,0.34,0.82)==0 && IslandMotion.blend(1,0.34,0.82)==1)
        print("PASS: timer, clipboard shelf, animation endpoints and monotonic no-overshoot interpolation.")
    }
}
