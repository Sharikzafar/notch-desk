import AppKit
import SwiftUI
import Combine
import IOKit.ps
import QuartzCore

private let shell = Color.black
private let surface = Color(white: 0.095)
private let secondarySurface = Color(white: 0.135)
private let quiet = Color(red: 0.63, green: 0.63, blue: 0.65)
private let primaryInk = Color(red: 0.96, green: 0.97, blue: 0.97)
private let accent = Color(red: 0.71, green: 0.95, blue: 0.84)
private let panelWidth: CGFloat = 536
private let bodyHeight: CGFloat = 292

enum DeskPage: String, CaseIterable, Identifiable {
    case home = "Overview", focus = "Focus", clipboard = "Clipboard", notes = "Notes"
    var id: Self { self }
    var icon: String {
        switch self {
        case .home: return "square.grid.2x2"
        case .focus: return "timer"
        case .clipboard: return "doc.on.clipboard"
        case .notes: return "square.and.pencil"
        }
    }
}

@MainActor final class DeskState: ObservableObject {
    @Published var progress: Double = 0
    @Published var page: DeskPage = .home
    @Published var pinned = false
    @Published var notchWidth: CGFloat = 0
    @Published var notchHeight: CGFloat = 30
    @Published var hasNotch = false
    @Published var now = Date()
    @Published var batteryPercent: Int? = nil
    @Published var charging = false
    @Published var timer = FocusTimer()
    @Published var shelf = ClipShelf()
    @Published var notice = "Only text you capture is kept in this session."
    #if QA
    @Published var note = ""
    private let board = NSPasteboard(name: NSPasteboard.Name("net.sharik.notchdesk.uiqa.0_3"))
    func configureTestBoard() { ClipboardBridge.write("Review: notch edge, motion, and spacing",to:board) }
    #else
    @Published var note: String = UserDefaults.standard.string(forKey: "desk.note.v1") ?? "" {
        didSet { UserDefaults.standard.set(note, forKey: "desk.note.v1") }
    }
    private var board:NSPasteboard { .general }
    #endif
    var collapsedWidth: CGFloat { hasNotch ? notchWidth + 124 : 216 }
    var collapsedHeight: CGFloat { hasNotch ? max(28, notchHeight) : 32 }
    var batteryString: String { batteryPercent.map { "\($0)%" } ?? "—" }
    var focusProgress: Double { Double(timer.duration-timer.remaining)/Double(max(1,timer.duration)) }
    var clock: String { let c=Calendar.current.dateComponents([.hour,.minute],from:now);return String(format:"%02d:%02d",c.hour ?? 0,c.minute ?? 0) }
    func refresh() {
        now = Date(); timer.tick(now: now)
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for src in list {
            guard let d = IOPSGetPowerSourceDescription(info, src)?.takeUnretainedValue() as? [String: Any],
                  let current = d[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = d[kIOPSMaxCapacityKey] as? Int, maximum > 0 else { continue }
            let percent = min(100,max(0,Int((100*Double(current)/Double(maximum)).rounded())))
            if batteryPercent != percent { batteryPercent = percent }
            let charge = (d[kIOPSIsChargingKey] as? Bool) ?? false
            if charging != charge { charging = charge }
            return
        }
    }
    func toggleTimer() {
        if timer.running { timer.pause() } else { timer.start() }
    }
    func capture() {
        switch ClipboardBridge.read(board) {
        case .privateItem: notice = "Private clipboard item ignored."
        case .empty: notice = "Clipboard contains no plain text."
        case .tooLong: notice = "Text exceeds the 8,000-character limit."
        case .text(let text): shelf.capture(text); notice = "Text captured."
        }
    }
    func copy(_ text: String) {
        if ClipboardBridge.write(text,to:board) { notice = "Copied to clipboard." }
    }
    func clear() { shelf.clear(); notice = "Shelf cleared. Current clipboard unchanged." }
}

struct IslandShape: Shape {
    var top: CGFloat
    var bottom: CGFloat
    var hardware: Bool
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        let t = min(top, w/5, h/2.2), b = min(bottom, w/4, h/2)
        if !hardware {
            return RoundedRectangle(cornerRadius: min(bottom,h/2), style: .continuous).path(in:r)
        }
        // The shoulder flares OUT toward the top edge and curls IN toward the tray.
        // There is no inset radius or outline between the physical camera and black shell.
        var p = Path()
        p.move(to: CGPoint(x:0,y:0))
        p.addLine(to: CGPoint(x:w,y:0))
        p.addQuadCurve(to: CGPoint(x:w-t,y:t), control: CGPoint(x:w-t,y:0))
        p.addLine(to: CGPoint(x:w-t,y:h-b))
        p.addQuadCurve(to: CGPoint(x:w-t-b,y:h), control: CGPoint(x:w-t,y:h))
        p.addLine(to: CGPoint(x:t+b,y:h))
        p.addQuadCurve(to: CGPoint(x:t,y:h-b), control: CGPoint(x:t,y:h))
        p.addLine(to: CGPoint(x:t,y:t))
        p.addQuadCurve(to: CGPoint(x:0,y:0), control: CGPoint(x:t,y:0))
        p.closeSubpath()
        return p
    }
}

struct SoftControl: ButtonStyle {
    var active = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(active ? Color.black : primaryInk)
            .padding(.horizontal, 12).frame(height: 28)
            .background(active ? accent.opacity(configuration.isPressed ? 0.8 : 1) : Color.white.opacity(configuration.isPressed ? 0.12 : 0.065), in: RoundedRectangle(cornerRadius: 8))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct DeskTile: ViewModifier {
    var radius: CGFloat = 13
    func body(content: Content) -> some View {
        content.padding(12)
            .background(
                LinearGradient(colors:[Color(white:0.125), Color(white:0.075)],startPoint:.topLeading,endPoint:.bottomTrailing),
                in: RoundedRectangle(cornerRadius: radius, style:.continuous)
            )
    }
}
extension View { func deskTile() -> some View { modifier(DeskTile()) } }

struct MiniHeader: View {
    let icon: String
    let title: String
    var body: some View {
        HStack(spacing:5) {
            Image(systemName:icon).font(.system(size:11,weight:.medium))
            Text(title).font(.system(size:11,weight:.medium))
        }.foregroundStyle(quiet)
    }
}

struct ProgressMeter: View {
    let value: Double
    var color: Color = accent
    var body: some View {
        GeometryReader { geo in
            Capsule().fill(Color.white.opacity(0.09))
                .overlay(alignment:.leading) {
                    Capsule().fill(color).frame(width:geo.size.width*CGFloat(min(1,max(0,value))))
                }
        }.frame(height:4)
    }
}

struct DashboardView: View {
    @ObservedObject var state: DeskState
    let togglePin: () -> Void
    let collapse: () -> Void
    let quit: () -> Void
    var body: some View {
        VStack(spacing:8) {
            header
            Group {
                switch state.page {
                case .home: home
                case .focus: focus
                case .clipboard: clipboard
                case .notes: notes
                }
            }
            .frame(maxWidth:.infinity).frame(height:190)
            .id(state.page)
            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(x:0,y:5)), removal:.opacity))
            nav
        }
        .padding(.horizontal,16).padding(.top,4).padding(.bottom,9)
        .frame(width:panelWidth-30,height:bodyHeight,alignment:.top)
        .foregroundStyle(primaryInk)
        .preferredColorScheme(.dark)
        .animation(.easeOut(duration:0.19),value:state.page)
    }
    private var header: some View {
        HStack(spacing:7) {
            Image(systemName:state.page.icon).font(.system(size:13,weight:.semibold))
            Text(state.page.rawValue).font(.system(size:13,weight:.semibold))
            Text(state.now,format:.dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .font(.system(size:11)).foregroundStyle(quiet).padding(.leading,1)
            Spacer()
            Button(action:togglePin) {
                Image(systemName:state.pinned ? "pin.fill" : "pin")
                    .font(.system(size:12,weight:.medium)).foregroundStyle(state.pinned ? accent : quiet)
                    .frame(width:28,height:25)
            }.buttonStyle(.plain).help(state.pinned ? "Unpin panel" : "Keep panel open")
                .accessibilityLabel(state.pinned ? "Unpin panel" : "Pin panel")
            Menu {
                Button("Quit Notch Desk",action:quit)
            } label: {
                Image(systemName:"ellipsis").font(.system(size:12,weight:.semibold)).foregroundStyle(quiet).frame(width:23,height:25)
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel("More options")
            Button(action:collapse) {
                Image(systemName:"chevron.up").font(.system(size:12,weight:.semibold))
                    .foregroundStyle(quiet).frame(width:28,height:25)
            }.buttonStyle(.plain).help("Collapse panel").accessibilityLabel("Collapse panel")
        }.frame(height:29)
    }
    private var home: some View {
        VStack(spacing:8) {
            HStack(spacing:8) {
                VStack(alignment:.leading,spacing:7) {
                    MiniHeader(icon:"clock",title:"Clock")
                    Spacer(minLength:0)
                    Text(state.now,format:.dateTime.hour().minute())
                        .font(.system(size:24,weight:.semibold,design:.rounded)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.75).frame(height:29,alignment:.leading)
                    Text(state.now,format:.dateTime.weekday(.wide)).font(.system(size:10)).foregroundStyle(quiet).frame(height:13,alignment:.leading)
                }.frame(maxWidth:.infinity,alignment:.leading).frame(height:86).deskTile()
                VStack(alignment:.leading,spacing:7) {
                    MiniHeader(icon:state.charging ? "bolt.fill" : "battery.100",title:"Battery")
                    Spacer(minLength:0)
                    Text(state.batteryString).font(.system(size:24,weight:.semibold,design:.rounded)).monospacedDigit().frame(height:29,alignment:.leading)
                    if let pct = state.batteryPercent {
                        ProgressMeter(value:Double(pct)/100,color:state.charging ? accent : primaryInk).frame(height:13,alignment:.center)
                    } else { Text("Unavailable").font(.system(size:10)).foregroundStyle(quiet) }
                }.frame(maxWidth:.infinity,alignment:.leading).frame(height:86).deskTile()
                Button { state.page = .focus } label: {
                    VStack(alignment:.leading,spacing:7) {
                        MiniHeader(icon:"timer",title:"Focus")
                        Spacer(minLength:0)
                        HStack(spacing:5) {
                            Text(state.timer.display).font(.system(size:23,weight:.semibold,design:.rounded)).monospacedDigit()
                            Spacer(minLength:0)
                            Image(systemName:state.timer.running ? "waveform" : "chevron.right")
                                .font(.system(size:13)).foregroundStyle(accent)
                        }.lineLimit(1).minimumScaleFactor(0.75).frame(height:29,alignment:.leading)
                        ProgressMeter(value:state.focusProgress).frame(height:13,alignment:.center)
                    }.frame(maxWidth:.infinity,alignment:.leading).frame(height:86).deskTile()
                }.buttonStyle(.plain).accessibilityLabel("Open focus timer")
            }.frame(height:110)
            HStack(spacing:8) {
                quickTile(.clipboard,main:state.shelf.items.isEmpty ? "Ready to capture" : "\(state.shelf.items.count) saved",detail:"Session-only")
                quickTile(.notes,main:state.note.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty ? "Jot something down" : "Open scratchpad",detail:"Saved on this Mac")
            }.frame(height:72)
        }.frame(maxWidth:.infinity,maxHeight:.infinity)
    }
    private func quickTile(_ page:DeskPage, main:String, detail:String) -> some View {
        Button { state.page=page } label: {
            HStack(alignment:.center,spacing:9) {
                Image(systemName:page.icon).font(.system(size:19,weight:.regular)).foregroundStyle(primaryInk)
                    .frame(width:33,height:33)
                    .background(Color.white.opacity(0.06),in:RoundedRectangle(cornerRadius:9))
                VStack(alignment:.leading,spacing:3) {
                    Text(main).font(.system(size:12,weight:.semibold)).lineLimit(1)
                    Text(detail).font(.system(size:10)).foregroundStyle(quiet).lineLimit(1)
                }
                Spacer(minLength:3)
                Image(systemName:"chevron.right").font(.system(size:10,weight:.semibold)).foregroundStyle(quiet)
            }.frame(maxWidth:.infinity,alignment:.leading).frame(height:46).deskTile()
        }.buttonStyle(.plain).accessibilityLabel("Open \(page.rawValue)")
    }
    private var focus: some View {
        HStack(spacing:14) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.075),lineWidth:5)
                Circle().trim(from:0,to:max(0.008,CGFloat(state.focusProgress)))
                    .stroke(accent,style:StrokeStyle(lineWidth:5,lineCap:.round)).rotationEffect(.degrees(-90))
                VStack(spacing:5) {
                    Text(state.timer.display).font(.system(size:27,weight:.semibold,design:.rounded)).monospacedDigit()
                    Text(state.timer.running ? "Focusing" : (state.timer.completed ? "Complete" : "Ready"))
                        .font(.system(size:10)).foregroundStyle(quiet)
                }
            }.frame(width:135,height:135).padding(8)
            VStack(alignment:.leading,spacing:10) {
                MiniHeader(icon:"timer",title:"Session length")
                HStack(spacing:6) {
                    Button("25 min"){state.timer.preset(minutes:25)}.buttonStyle(SoftControl(active:state.timer.duration==1500))
                    Button("5 min"){state.timer.preset(minutes:5)}.buttonStyle(SoftControl(active:state.timer.duration==300))
                }
                HStack(spacing:8) {
                    Button { state.toggleTimer() } label: {
                        Label(state.timer.running ? "Pause" : (state.timer.completed ? "Restart" : "Start"),systemImage:state.timer.running ? "pause.fill":"play.fill")
                    }.buttonStyle(SoftControl(active:true))
                    Button { state.timer.reset() } label: {Label("Reset",systemImage:"arrow.counterclockwise")}.buttonStyle(SoftControl())
                }
                Text(state.timer.running ? "Pause whenever you need a break." : (state.timer.completed ? "Session complete." : "Choose a duration and press Start.")).font(.system(size:11)).foregroundStyle(quiet)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }.frame(maxWidth:.infinity,maxHeight:.infinity).deskTile()
    }
    private var clipboard: some View {
        VStack(alignment:.leading,spacing:9) {
            HStack {
                MiniHeader(icon:"doc.on.clipboard",title:"\(state.shelf.items.count) captured")
                Spacer()
                Button("Clear") { state.clear() }.buttonStyle(SoftControl()).disabled(state.shelf.items.isEmpty)
                Button("Capture") { state.capture() }.buttonStyle(SoftControl(active:true))
            }
            if state.shelf.items.isEmpty {
                VStack(spacing:8) {
                    Image(systemName:"doc.on.clipboard").font(.system(size:26,weight:.ultraLight)).foregroundStyle(quiet)
                    Text("Nothing captured yet").font(.system(size:13,weight:.medium))
                    Text("Copy text in any app, then select Capture.").font(.system(size:11)).foregroundStyle(quiet)
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            } else {
                ScrollView {
                    VStack(spacing:5) {
                        ForEach(state.shelf.items,id:\.self){ value in
                            Button { state.copy(value) } label: {
                                HStack {
                                    Text(value.replacingOccurrences(of:"\n",with:" ")).font(.system(size:12)).lineLimit(1)
                                    Spacer()
                                    Image(systemName:"doc.on.doc").foregroundStyle(quiet)
                                }.padding(.horizontal,9).frame(height:30)
                                    .background(Color.white.opacity(0.06),in:RoundedRectangle(cornerRadius:7))
                            }.buttonStyle(.plain).help("Copy captured text")
                        }
                    }
                }
            }
            Text(state.notice).font(.system(size:10)).foregroundStyle(quiet).lineLimit(1)
        }.frame(maxWidth:.infinity,maxHeight:.infinity).deskTile()
    }
    private var notes: some View {
        VStack(alignment:.leading,spacing:8) {
            HStack {
                MiniHeader(icon:"square.and.pencil",title:"Scratchpad")
                Spacer()
                Text("On-device").font(.system(size:10)).foregroundStyle(quiet)
            }
            ZStack(alignment:.topLeading) {
                if state.note.isEmpty {
                    Text("Write a thought…").font(.system(size:13)).foregroundStyle(quiet)
                        .padding(.horizontal,6).padding(.vertical,8).allowsHitTesting(false)
                }
                TextEditor(text:$state.note)
                    .font(.system(size:13)).scrollContentBackground(.hidden).scrollIndicators(.hidden)
                    .foregroundStyle(primaryInk).accessibilityLabel("Scratchpad")
                    .padding(1)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
                .padding(6).background(Color.black.opacity(0.34),in:RoundedRectangle(cornerRadius:9))
            Text("Saved automatically on this Mac.").font(.system(size:10)).foregroundStyle(quiet)
        }.frame(maxWidth:.infinity,maxHeight:.infinity).deskTile()
    }
    private var nav: some View {
        HStack(spacing:4) {
            ForEach(DeskPage.allCases) { page in
                Button { state.page=page } label: {
                    HStack(spacing:6) {
                        Image(systemName:page.icon).font(.system(size:13,weight:.medium))
                        Text(page.rawValue).font(.system(size:11,weight:state.page==page ? .semibold : .regular))
                    }.foregroundStyle(state.page==page ? primaryInk : quiet)
                        .frame(maxWidth:.infinity).frame(height:31)
                        .background(state.page==page ? Color.white.opacity(0.09) : Color.clear,in:RoundedRectangle(cornerRadius:8))
                }.buttonStyle(.plain).accessibilityLabel(page.rawValue+" tab").accessibilityAddTraits(state.page==page ? .isSelected : [])
            }
        }.padding(3).background(Color.white.opacity(0.045),in:RoundedRectangle(cornerRadius:11)).frame(height:37)
    }
}

struct IslandShell: View {
    @ObservedObject var state: DeskState
    let open: () -> Void
    let pin: () -> Void
    let close: () -> Void
    let quit: () -> Void
    var body: some View {
        IslandMorph(progress:state.progress,state:state,open:open,pin:pin,close:close,quit:quit)
    }
}

struct IslandMorph: View, Animatable {
    var progress: Double
    let state: DeskState
    let open: () -> Void
    let pin: () -> Void
    let close: () -> Void
    let quit: () -> Void
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
    var body: some View {
        GeometryReader { geo in
            let p=min(1,max(0,progress))
            let wp=min(1,p*1.06)
            let hp=max(0,(p-0.04)/0.96)
            let width=state.collapsedWidth+(panelWidth-state.collapsedWidth)*CGFloat(wp)
            let height=state.collapsedHeight+bodyHeight*CGFloat(hp)
            let shape=IslandShape(top:5+10*CGFloat(p),bottom:14+10*CGFloat(p),hardware:state.hasNotch)
            let reveal=IslandMotion.blend(p,0.43,0.94)
            let fit=max(0.01,min(1,min(width/panelWidth,(height-state.collapsedHeight)/bodyHeight)))
            ZStack {
                shape.fill(shell)
                wings
                    .frame(width:state.collapsedWidth,height:state.collapsedHeight)
                    .position(x:width/2,y:state.collapsedHeight/2)
                    .opacity(1-IslandMotion.blend(p,0.05,0.46))
                    .allowsHitTesting(p<0.22)
                    .accessibilityHidden(p>0.25)
                DashboardView(state:state,togglePin:pin,collapse:close,quit:quit)
                    .frame(width:panelWidth,height:bodyHeight)
                    .scaleEffect(fit,anchor:.top)
                    .position(x:width/2,y:state.collapsedHeight+bodyHeight/2)
                    .opacity(reveal)
                    .allowsHitTesting(p>0.88)
                    .accessibilityHidden(p<0.88)
            }
            .frame(width:width,height:height)
            .clipShape(shape)
            .position(x:geo.size.width/2,y:height/2)
        }.background(Color.clear)
    }
    private var wings: some View {
        Button(action:open) {
            HStack(spacing:0) {
                HStack(spacing:4) {
                    Circle().fill(state.timer.running ? accent : Color.white.opacity(0.65)).frame(width:4,height:4)
                    Text(state.timer.running ? state.timer.display : state.clock)
                        .font(.system(size:10,weight:.medium,design:.monospaced)).lineLimit(1).minimumScaleFactor(0.7)
                }.frame(width:state.hasNotch ? 62:102)
                if state.hasNotch { Color.clear.frame(width:state.notchWidth) }
                else { Spacer(minLength:0) }
                HStack(spacing:5) {
                    Image(systemName:state.charging ? "bolt.fill" : "battery.100")
                        .font(.system(size:11,weight:.medium))
                        .foregroundStyle(state.charging ? accent : primaryInk)
                    Text(state.batteryString).font(.system(size:10,weight:.medium,design:.monospaced))
                }.frame(width:state.hasNotch ? 62:102)
            }.foregroundStyle(primaryInk).frame(height:state.collapsedHeight).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel("Expand Notch Desk")
    }
}

final class DeskPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func performKeyEquivalent(with event:NSEvent)->Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask).contains(.command),
            let responder=firstResponder as? NSTextView,
            let key=event.charactersIgnoringModifiers?.lowercased() {
            let command:[String:String] = ["a":"selectAll:","c":"copy:","x":"cut:","v":"paste:","z":event.modifierFlags.contains(.shift) ? "redo:" : "undo:"]
            if let action=command[key],responder.tryToPerform(NSSelectorFromString(action),with:self){return true}
        }
        return super.performKeyEquivalent(with:event)
    }
}

@MainActor final class DeskController: NSObject,NSApplicationDelegate {
    private let state = DeskState()
    private var panel: DeskPanel!
    private var host:NSHostingView<IslandShell>!
    private var ticker:Timer?
    private var hoverTicker:Timer?
    private var motionGeneration=0
    private var transitioning=false
    private var canvasExpanded=false
    private var statusItem:NSStatusItem?
    private var target:Double = 0
    private var centerX:CGFloat = 0
    private var topY:CGFloat = 0
    private var hoverSince:Date?
    private var awaySince:Date?
    private var suppressUntil = Date.distantPast
    #if QA
    private var transitionStart:CFTimeInterval=0
    private var frameWrites=0
    private var pageObserver:AnyCancellable?
    private var qaDir:URL { Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("QA",isDirectory:true) }
    private func capturePanel(_ name:String) {
        guard let bitmap=host.bitmapImageRepForCachingDisplay(in:host.bounds) else{return}
        host.cacheDisplay(in:host.bounds,to:bitmap)
        if let data=bitmap.representation(using:.png,properties:[:]){
            try? FileManager.default.createDirectory(at:qaDir,withIntermediateDirectories:true)
            try? data.write(to:qaDir.appendingPathComponent(name+".png"),options:.atomic)
        }
    }
    private func captureStable() {
        DispatchQueue.main.asyncAfter(deadline:.now()+0.15){[weak self] in
            guard let self=self else{return}
            if self.state.progress==0{self.capturePanel("collapsed")}
            else if self.state.progress==1{self.capturePanel(self.state.page.rawValue.lowercased())}
        }
    }
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        panel = DeskPanel(contentRect:NSRect(x:0,y:0,width:216,height:32),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.isOpaque=false; panel.backgroundColor = .clear; panel.hasShadow=false
        panel.level=NSWindow.Level(rawValue:NSWindow.Level.mainMenu.rawValue+3)
        panel.isMovable=false; panel.hidesOnDeactivate=false; panel.becomesKeyOnlyIfNeeded=false
        panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.isReleasedWhenClosed=false
        host=NSHostingView(rootView:IslandShell(state:state,open:{[weak self] in self?.setExpanded(true,pin:true)},pin:{[weak self] in self?.togglePin()},close:{[weak self] in self?.setExpanded(false)},quit:{NSApp.terminate(nil)}))
        host.sizingOptions=[]
        host.autoresizingMask=[.width,.height]
        panel.contentView=host
        let item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        item.button?.image=NSImage(systemSymbolName:"rectangle.topthird.inset.filled",accessibilityDescription:"Notch Desk")
        item.button?.toolTip="Notch Desk"
        let menu=NSMenu()
        let show=NSMenuItem(title:"Toggle Notch Desk",action:#selector(toggle),keyEquivalent:"")
        show.target=self;menu.addItem(show);menu.addItem(.separator())
        let quit=NSMenuItem(title:"Quit Notch Desk",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        quit.target=NSApp;menu.addItem(quit);item.menu=menu;statusItem=item
        configureScreen(); state.refresh(); layoutWindow(expanded:false)
        panel.orderFrontRegardless()
        #if QA
        state.configureTestBoard()
        pageObserver=state.$page.dropFirst().sink{[weak self] _ in self?.captureStable()}
        captureStable()
        #endif
        ticker=Timer.scheduledTimer(withTimeInterval:1,repeats:true){[weak self] _ in
            DispatchQueue.main.async{self?.state.refresh()}
        }
        let ht=Timer(timeInterval:0.05,repeats:true){[weak self] _ in DispatchQueue.main.async{self?.checkHover()}}
        RunLoop.main.add(ht,forMode:.common); hoverTicker=ht
        NotificationCenter.default.addObserver(self,selector:#selector(screenChanged),name:NSApplication.didChangeScreenParametersNotification,object:nil)
    }
    @objc private func toggle() { setExpanded(target<0.5,pin:target<0.5) }
    private func togglePin() {
        state.pinned.toggle(); awaySince=nil
        if !state.pinned {
            panel.makeFirstResponder(nil)
            panel.resignKey()
        }
    }
    @objc private func screenChanged() { configureScreen();layoutWindow(expanded:canvasExpanded) }
    private func configureScreen() {
        guard let screen=NSScreen.screens.first(where:{$0.safeAreaInsets.top>0}) ?? NSScreen.main else{return}
        centerX=screen.frame.midX; state.hasNotch=false; state.notchWidth=0; state.notchHeight=32
        if screen.safeAreaInsets.top>0,
           let left=screen.auxiliaryTopLeftArea,let right=screen.auxiliaryTopRightArea,right.minX>left.maxX {
            state.notchWidth=right.minX-left.maxX
            state.notchHeight=screen.safeAreaInsets.top
            centerX=left.maxX+state.notchWidth/2
            state.hasNotch=true
        }
        topY=state.hasNotch ? screen.frame.maxY : screen.visibleFrame.maxY-4
    }
    private func layoutWindow(expanded:Bool) {
        canvasExpanded=expanded
        let width=expanded ? panelWidth:state.collapsedWidth
        let height=state.collapsedHeight+(expanded ? bodyHeight:0)
        let frame=NSRect(x:centerX-width/2,y:topY-height,width:width,height:height)
        // A single frame resize at either end. SwiftUI owns the morph inside this fixed canvas.
        if panel.frame != frame {
            panel.setFrame(frame,display:true,animate:false)
            #if QA
            frameWrites += 1
            #endif
        }
    }
    private func setExpanded(_ expanded:Bool,pin:Bool=false) {
        if expanded {
            if pin {state.pinned=true}
            hoverSince=nil;awaySince=nil
        } else {
            state.pinned=false;hoverSince=nil;awaySince=nil
            suppressUntil=Date().addingTimeInterval(0.55)
            panel.makeFirstResponder(nil);panel.resignKey()
        }
        let next:Double=expanded ? 1:0
        guard target != next else{return}
        target=next;motionGeneration += 1
        let token=motionGeneration
        transitioning=true
        #if QA
        frameWrites=0;transitionStart=CACurrentMediaTime()
        #endif
        if expanded && !canvasExpanded {layoutWindow(expanded:true)}
        let reduced=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if reduced {
            state.progress=next;completeTransition(token:token,expanded:expanded);return
        }
        // True SwiftUI interpolation. Retargets naturally from the presentation value.
        let motion:Animation=expanded ? .spring(response:0.46,dampingFraction:0.94) :
            .timingCurve(0.32,0.0,0.22,1.0,duration:0.30)
        withAnimation(motion,completionCriteria:.removed) {
            state.progress=next
        } completion: { [weak self] in
            self?.completeTransition(token:token,expanded:expanded)
        }
    }
    private func completeTransition(token:Int,expanded:Bool) {
        guard token==motionGeneration else{return}
        transitioning=false
        if !expanded {layoutWindow(expanded:false)}
        #if QA
        let result:[String:Any]=["duration":CACurrentMediaTime()-transitionStart,"windowFrameWrites":frameWrites,"fixedCanvas":true,"expanded":expanded]
        try? FileManager.default.createDirectory(at:qaDir,withIntermediateDirectories:true)
        if let data=try? JSONSerialization.data(withJSONObject:result,options:[.prettyPrinted,.sortedKeys]){
            try? data.write(to:qaDir.appendingPathComponent(expanded ? "expand-motion.json":"collapse-motion.json"),options:.atomic)
        }
        captureStable()
        #endif
    }
    private func checkHover() {
        let now=Date()
        let cursor=NSEvent.mouseLocation
        let closed=NSRect(x:centerX-state.collapsedWidth/2,y:topY-state.collapsedHeight,width:state.collapsedWidth,height:state.collapsedHeight).insetBy(dx:-1,dy:-2)
        if target<0.5 {
            awaySince=nil
            guard now>suppressUntil,closed.contains(cursor) else{hoverSince=nil;return}
            if hoverSince==nil{hoverSince=now}
            if let entered=hoverSince,now.timeIntervalSince(entered)>=0.16{setExpanded(true)}
        } else {
            hoverSince=nil
            let region=panel.frame.insetBy(dx:-4,dy:-4)
            if transitioning || state.pinned || panel.isKeyWindow || region.contains(cursor){awaySince=nil;return}
            if awaySince==nil{awaySince=now}
            if let left=awaySince,now.timeIntervalSince(left)>=0.6{setExpanded(false)}
        }
    }
    func applicationWillTerminate(_ notification:Notification) {
        ticker?.invalidate();hoverTicker?.invalidate()
    }
}
@main struct NotchDeskMain {
    @MainActor static func main() {
        let app=NSApplication.shared
        let delegate=DeskController()
        app.delegate=delegate
        withExtendedLifetime(delegate){app.run()}
    }
}
