// notch_panel: panels that drop out of the notch, for any bar widget.
//
//   notch_panel                show nothing; just be resident
//   notch_panel toggle NAME    show panel NAME, switch to it, or hide it if it's showing
//   notch_panel show NAME [--hover]
//                              show panel NAME (--hover: opened by pointing at its
//                              chip, so it leaves keyboard focus alone)
//   notch_panel prefetch NAME  fetch NAME's content ahead of showing it
//   notch_panel hide           hide whatever is showing
//
// One resident instance holds LOCK; later invocations hand their request to it
// (distributed notification) and exit. Built by utils/notch_widget.lua.
// See PANELS.md for the content format and how to add a widget.
//
// A panel's content (a PanelDoc, JSON) comes from either
//   * a command, if ~/.config/sketchybar/panels/NAME.json says
//     { "command": "...", "interval": 1 }: run when the panel opens, every
//     interval seconds while it's open, and right after any action; or
//   * the file ~/.cache/sketchybar/panels/NAME.json, which a widget rewrites
//     whenever its state changes (re-read while the panel is open).

import AppKit
import SwiftUI

let cacheDir = NSHomeDirectory() + "/.cache/sketchybar"
let contentDir = cacheDir + "/panels"
let configDir = NSHomeDirectory() + "/.config/sketchybar/panels"
let lockPath = cacheDir + "/notch_panel.lock"
let requestName = Notification.Name("local.notchpanel.request")

// Layout, in points
let defaultWidth: CGFloat = 440
let maxWidth: CGFloat = 640
let maxHeight: CGFloat = 640
let ear: CGFloat = 10          // concave corners where the panel meets the screen top
let openRadius: CGFloat = 24   // bottom corners, open
let rowHeight: CGFloat = 50
let pad: CGFloat = 8

// MARK: - Content format

struct PanelDoc: Decodable, Equatable {
    var title: String?         // left of the notch
    var subtitle: String?      // right of the notch
    var width: CGFloat?
    var action: String?        // clicking the top band (where a hover-opened panel covers its chip)
    var blocks: [Block] = []
}

struct Block: Decodable, Equatable {
    var type: String           // rows | media | text
    // rows
    var rows: [RowItem]?
    var empty: String?
    // text
    var text: String?
    // media
    var artwork: String?       // URL or file path
    var title: String?
    var subtitle: String?
    var position: Double?      // seconds, at the time the doc was produced
    var duration: Double?      // seconds
    var playing: Bool?
    var action: String?        // clicking the artwork / title
    var buttons: [ButtonItem]?
}

struct RowItem: Decodable, Equatable {
    var id: String?
    var title: String
    var subtitle: String?
    var dot: String?           // color: name or #rrggbb
    var pulse: Bool?           // animate the dot (e.g. working)
    var icon: String?          // SF Symbol, instead of a dot
    var unread: Bool?          // blue dot in the gutter
    var badge: Badge?
    var trailing: String?
    var time: String?          // ISO 8601; shown as "now", "3m", "2h"
    var action: String?        // shell command on click / return
    var close: Bool?           // hide the panel after the action (default true)
}

struct Badge: Decodable, Equatable {
    var text: String
    var color: String?
}

struct ButtonItem: Decodable, Equatable {
    var icon: String           // SF Symbol
    var action: String
    var key: String?           // "space", "left", "right", or one character
    var large: Bool?
    var close: Bool?           // default false
}

struct PanelConfig: Decodable {
    var command: String?
    var interval: Double?
}

// MARK: - Helpers

func namedColor(_ s: String?) -> Color {
    switch s ?? "" {
    case "amber", "working", "orange": return Color(red: 1.0, green: 0.62, blue: 0.04)
    case "red", "blocked", "error": return Color(red: 1.0, green: 0.27, blue: 0.23)
    case "blue", "unread": return Color(red: 0.04, green: 0.52, blue: 1.0)
    case "green", "done": return Color(red: 0.2, green: 0.84, blue: 0.29)
    case "white": return .white
    case let hex where hex.hasPrefix("#") && hex.count == 7:
        let v = Int(hex.dropFirst(), radix: 16) ?? 0
        return Color(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    default: return .white.opacity(0.35)  // calm / gray
    }
}

func parseDate(_ s: String) -> Date? {
    // ISO8601DateFormatter takes at most milliseconds
    let trimmed = s.replacingOccurrences(of: #"(\.\d{3})\d+"#, with: "$1", options: .regularExpression)
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = f.date(from: trimmed) { return d }
    f.formatOptions = [.withInternetDateTime]
    return f.date(from: trimmed)
}

func ago(_ s: String?) -> String {
    guard let s, let d = parseDate(s) else { return "" }
    let t = Int(Date().timeIntervalSince(d))
    if t < 60 { return "now" }
    if t < 3600 { return "\(t / 60)m" }
    if t < 86400 { return "\(t / 3600)h" }
    return "\(t / 86400)d"
}

func clock(_ t: Double) -> String {
    let s = max(0, Int(t.rounded()))
    return String(format: "%d:%02d", s / 60, s % 60)
}

func shell(_ cmd: String, done: ((Data) -> Void)? = nil) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/bin/sh")
    p.arguments = ["-c", cmd]
    let out = Pipe()
    p.standardOutput = out
    p.standardError = FileHandle.nullDevice
    p.terminationHandler = { _ in
        let data = out.fileHandleForReading.readDataToEndOfFile()
        DispatchQueue.main.async { done?(data) }
    }
    try? p.run()
}

// MARK: - Model

final class Model: ObservableObject {
    /// Open drops the panel to its content's height; wide spreads it past the notch.
    @Published var open = false
    @Published var wide = false
    @Published var name: String?
    @Published var doc = PanelDoc()
    @Published var fetchedAt = Date()
    @Published var selection: Int?
    @Published var contentHeight: CGFloat = 0

    private var config: PanelConfig?
    private var stamp: Date?
    private var running = false
    private var pending = false   // a forced refresh asked for while one was running
    private var lastRun = Date.distantPast
    /// Last content per panel: reopening starts from it, so the panel opens
    /// around real content instead of growing again when a command answers.
    private var cache: [String: PanelDoc] = [:]
    /// Called once with the first content after load (see Panel.show)
    var onFirstDoc: (() -> Void)?

    func hasContent(_ name: String) -> Bool { cache[name] != nil }

    /// Fetch a command panel's content into the cache ahead of showing it (a
    /// hover chip asks while the pointer dwells), so it opens around fresh content.
    func prefetch(_ name: String) {
        guard name != self.name || !open else { return }
        let path = configDir + "/" + name + ".json"
        guard let cfg = FileManager.default.contents(atPath: path).flatMap({ try? JSONDecoder().decode(PanelConfig.self, from: $0) }),
              let cmd = cfg.command else { return }
        shell(cmd) { [weak self] data in
            if let d = try? JSONDecoder().decode(PanelDoc.self, from: data) { self?.cache[name] = d }
        }
    }

    var width: CGFloat { min(doc.width ?? defaultWidth, maxWidth) }

    /// Every row across the blocks, in order: what the arrow keys move through.
    var rows: [RowItem] { doc.blocks.flatMap { $0.type == "rows" ? ($0.rows ?? []) : [] } }
    var buttons: [ButtonItem] { doc.blocks.flatMap { $0.buttons ?? [] } }

    func load(_ name: String) {
        self.name = name
        stamp = nil
        lastRun = .distantPast
        pending = false
        let path = configDir + "/" + name + ".json"
        config = FileManager.default.contents(atPath: path).flatMap { try? JSONDecoder().decode(PanelConfig.self, from: $0) }
        doc = cache[name] ?? PanelDoc()
        refresh(force: true)
    }

    func refresh(force: Bool = false) {
        guard let name else { return }
        if let cmd = config?.command {
            let interval = config?.interval ?? 1
            if running {
                if force { pending = true }
                return
            }
            guard force || Date().timeIntervalSince(lastRun) >= interval else { return }
            running = true
            lastRun = Date()
            shell(cmd) { [weak self] data in
                guard let self else { return }
                self.running = false
                if self.name == name, let d = try? JSONDecoder().decode(PanelDoc.self, from: data) { self.apply(d) }
                if self.pending {
                    self.pending = false
                    self.refresh(force: true)
                }
            }
        } else {
            let path = contentDir + "/" + name + ".json"
            let mtime = (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date
            if !force && mtime != nil && mtime == stamp { return }
            stamp = mtime
            guard let data = FileManager.default.contents(atPath: path),
                  let d = try? JSONDecoder().decode(PanelDoc.self, from: data) else { return }
            apply(d)
        }
    }

    private func apply(_ d: PanelDoc) {
        fetchedAt = Date()
        if let name { cache[name] = d }
        if d != doc {
            if open {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { doc = d }
            } else {
                doc = d
            }
        }
        if let first = onFirstDoc {
            onFirstDoc = nil
            first()
        }
        let n = rows.count
        if let s = selection, s >= n { selection = n == 0 ? nil : n - 1 }
    }

    /// Run an action, then refresh soon so the panel shows its effect.
    func run(_ action: String) {
        shell(action) { [weak self] _ in self?.refresh(force: true) }
    }
}

// MARK: - Shape

/// The notch grown downward: flat top along the screen edge with concave ears,
/// straight sides, rounded bottom. Centered horizontally, top-aligned.
struct NotchShape: Shape {
    var width: CGFloat
    var height: CGFloat
    var radius: CGFloat
    var ear: CGFloat

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(width, height), AnimatablePair(radius, ear)) }
        set {
            width = newValue.first.first; height = newValue.first.second
            radius = newValue.second.first; ear = newValue.second.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let top = rect.minY
        let x0 = rect.midX - width / 2, x1 = rect.midX + width / 2
        let y1 = top + height
        let r = min(radius, width / 2, height)
        let e = max(0, min(ear, height - r))
        var p = Path()
        p.move(to: CGPoint(x: x0 - e, y: top))
        if e > 0 { p.addArc(tangent1End: CGPoint(x: x0, y: top), tangent2End: CGPoint(x: x0, y: top + e), radius: e) }
        p.addArc(tangent1End: CGPoint(x: x0, y: y1), tangent2End: CGPoint(x: x1, y: y1), radius: r)
        p.addArc(tangent1End: CGPoint(x: x1, y: y1), tangent2End: CGPoint(x: x1, y: top), radius: r)
        if e > 0 {
            p.addArc(tangent1End: CGPoint(x: x1, y: top), tangent2End: CGPoint(x: x1 + e, y: top), radius: e)
        } else {
            p.addLine(to: CGPoint(x: x1, y: top))
        }
        p.addLine(to: CGPoint(x: x1 + e, y: top))
        p.closeSubpath()
        return p
    }
}

// MARK: - Block views

struct Dot: View {
    let color: Color
    let pulse: Bool
    @State private var on = false

    var body: some View {
        ZStack {
            if pulse {
                Circle()
                    .fill(color.opacity(0.35))
                    .frame(width: 8, height: 8)
                    .scaleEffect(on ? 2.2 : 1)
                    .opacity(on ? 0 : 1)
                    .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: on)
                    .onAppear { on = true }
            }
            Circle().fill(color).frame(width: 8, height: 8)
        }
        .frame(width: 18, height: 18)
    }
}

struct RowView: View {
    let row: RowItem
    let gutter: Bool
    let highlighted: Bool

    var body: some View {
        HStack(spacing: 8) {
            if gutter {
                Circle()
                    .fill(namedColor("unread"))
                    .frame(width: 6, height: 6)
                    .opacity(row.unread == true ? 1 : 0)
            }
            if let icon = row.icon {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(row.dot.map(namedColor) ?? .white.opacity(0.8))
                    .frame(width: 18, height: 18)
            } else if let dot = row.dot {
                Dot(color: namedColor(dot), pulse: row.pulse == true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.system(size: 13, weight: row.unread == true ? .semibold : .medium))
                    .foregroundStyle(.white.opacity(row.unread == false ? 0.88 : 1))
                    .lineLimit(1)
                if let sub = row.subtitle, !sub.isEmpty {
                    Text(sub)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: 8)
            if let badge = row.badge {
                let c = namedColor(badge.color ?? "red")
                Text(badge.text)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(c)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(c.opacity(0.16)))
            }
            if let t = row.trailing ?? (row.time.map { ago($0) }) {
                Text(t)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.35))
                    .frame(minWidth: 24, alignment: .trailing)
            }
        }
        .padding(.leading, gutter ? 6 : 10)
        .padding(.trailing, 12)
        .frame(maxWidth: .infinity, minHeight: rowHeight, maxHeight: rowHeight, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(highlighted ? 0.09 : 0))
        )
        .contentShape(Rectangle())
    }
}

struct ControlButton: View {
    let button: ButtonItem
    let perform: () -> Void
    @State private var hover = false

    var body: some View {
        let size: CGFloat = button.large == true ? 24 : 17
        Image(systemName: button.icon)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(.white.opacity(hover ? 1 : 0.85))
            .frame(width: 44, height: 40)
            .background(Circle().fill(.white.opacity(hover ? 0.1 : 0)).frame(width: 40, height: 40))
            .contentShape(Rectangle())
            .onHover { hover = $0 }
            .onTapGesture(perform: perform)
    }
}

struct MediaView: View {
    let block: Block
    let fetchedAt: Date
    let perform: (String) -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                artwork
                VStack(alignment: .leading, spacing: 3) {
                    Text(block.title ?? "")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(block.subtitle ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture { if let a = block.action { perform(a) } }

            if let duration = block.duration, duration > 0 {
                TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                    let elapsed = block.playing == true ? ctx.date.timeIntervalSince(fetchedAt) : 0
                    let pos = min(duration, (block.position ?? 0) + elapsed)
                    VStack(spacing: 4) {
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.15))
                                Capsule().fill(.white.opacity(0.85)).frame(width: g.size.width * pos / duration)
                            }
                        }
                        .frame(height: 4)
                        HStack {
                            Text(clock(pos))
                            Spacer()
                            Text("-" + clock(duration - pos))
                        }
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.4))
                    }
                }
            }

            if let buttons = block.buttons, !buttons.isEmpty {
                HStack(spacing: 18) {
                    ForEach(Array(buttons.enumerated()), id: \.offset) { _, b in
                        ControlButton(button: b) {
                            perform(b.action)
                            if b.close == true { Panel.shared.hide() }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .padding(.bottom, 2)
    }

    @ViewBuilder var artwork: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        Group {
            if let a = block.artwork, let url = a.hasPrefix("/") ? URL(fileURLWithPath: a) : URL(string: a) {
                CachedImage(url: url, placeholder: shape.fill(.white.opacity(0.08)))
            } else {
                shape.fill(.white.opacity(0.08))
            }
        }
        .frame(width: 60, height: 60)
        .clipShape(shape)
    }
}

/// Images kept in memory by URL, so reopening a panel doesn't fetch its artwork again.
final class ImageCache {
    static let shared = ImageCache()
    private var images: [URL: NSImage] = [:]
    private var loading: Set<URL> = []
    private var waiters: [URL: [(NSImage) -> Void]] = [:]

    func image(_ url: URL) -> NSImage? { images[url] }

    func load(_ url: URL, _ done: @escaping (NSImage) -> Void) {
        if let img = images[url] { return done(img) }
        waiters[url, default: []].append(done)
        guard !loading.contains(url) else { return }
        loading.insert(url)
        URLSession.shared.dataTask(with: url) { data, _, _ in
            DispatchQueue.main.async {
                self.loading.remove(url)
                guard let data, let img = NSImage(data: data) else { self.waiters[url] = nil; return }
                if self.images.count > 50 { self.images.removeAll() }
                self.images[url] = img
                self.waiters.removeValue(forKey: url)?.forEach { $0(img) }
            }
        }.resume()
    }
}

struct CachedImage<P: View>: View {
    let url: URL
    let placeholder: P
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let img = image ?? ImageCache.shared.image(url) {
                Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
            } else {
                placeholder
            }
        }
        .onAppear { load() }
        .onChange(of: url) { load() }
    }

    func load() {
        image = ImageCache.shared.image(url)
        if image == nil {
            ImageCache.shared.load(url) { img in withAnimation(.easeOut(duration: 0.2)) { image = img } }
        }
    }
}

// MARK: - Panel view

struct PanelView: View {
    @ObservedObject var model: Model
    let notch: CGSize
    @State private var hovered: Int?

    var openHeight: CGFloat { max(model.contentHeight, notch.height + rowHeight) }

    var shape: NotchShape {
        NotchShape(
            width: model.wide ? model.width : notch.width,
            height: model.open ? openHeight : notch.height,
            radius: model.open ? openRadius : 10,
            ear: model.wide ? ear : 0
        )
    }

    var body: some View {
        ZStack(alignment: .top) {
            shape.fill(Color.black)
                .shadow(color: .black.opacity(model.open ? 0.45 : 0), radius: 18, y: 8)
            content
                .frame(width: model.width, alignment: .top)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                    // content that changes while open (more rows, a longer list) grows the panel smoothly
                    if model.open && abs(h - model.contentHeight) > 0.5 {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { model.contentHeight = h }
                    } else {
                        model.contentHeight = h
                    }
                }
                .frame(width: model.width, height: maxHeight, alignment: .top)
                .opacity(model.open ? 1 : 0)
                .clipShape(shape)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(shape)
    }

    var content: some View {
        VStack(spacing: 0) {
            // the menu bar band, either side of the notch
            HStack(spacing: 0) {
                Text(model.doc.title ?? "")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                Spacer(minLength: notch.width + 16)
                Text(model.doc.subtitle ?? "")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            .padding(.horizontal, 22)
            .frame(height: notch.height)
            .contentShape(Rectangle())
            .onTapGesture { if let a = model.doc.action { model.run(a) } }

            VStack(spacing: 0) {
                let offsets = rowOffsets()
                ForEach(Array(model.doc.blocks.enumerated()), id: \.offset) { bi, block in
                    blockView(block, firstRow: offsets[bi])
                }
            }
            .padding(.horizontal, pad)
            .padding(.top, pad)
            .padding(.bottom, pad + 4)
        }
        .id(model.name)
    }

    /// Index of each block's first row in model.rows
    func rowOffsets() -> [Int] {
        var out: [Int] = []
        var n = 0
        for b in model.doc.blocks {
            out.append(n)
            if b.type == "rows" { n += b.rows?.count ?? 0 }
        }
        return out
    }

    @ViewBuilder func blockView(_ block: Block, firstRow: Int) -> some View {
        switch block.type {
        case "rows":
            let rows = block.rows ?? []
            let gutter = rows.contains { $0.unread != nil }
            if rows.isEmpty {
                message(block.empty ?? "Nothing here")
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                let index = firstRow + i
                RowView(row: row, gutter: gutter, highlighted: hovered == index || (hovered == nil && model.selection == index))
                    .onHover { inside in
                        if inside { hovered = index; model.selection = index } else if hovered == index { hovered = nil }
                    }
                    .onTapGesture { Panel.shared.perform(row) }
            }
        case "media":
            MediaView(block: block, fetchedAt: model.fetchedAt) { model.run($0) }
        default:
            message(block.text ?? "")
        }
    }

    func message(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(.white.opacity(0.45))
            .frame(maxWidth: .infinity, minHeight: rowHeight)
    }
}

// MARK: - Window

final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Clicks act at once, even when the panel isn't key (opened on hover).
final class FirstMouseHostingView<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class Panel: NSObject, NSWindowDelegate {
    static let shared = Panel()
    let model = Model()
    var window: KeyPanel!
    var hideWork: DispatchWorkItem?
    var clickMonitor: Any?
    var keyMonitor: Any?
    var refreshTimer: Timer?
    var pointerTimer: Timer?
    var screen: NSScreen?
    var notch = CGSize.zero
    var pointerWasInside = false
    var pointerLeftAt: Date?

    /// The notched screen and its notch size; the main screen and a notional notch elsewhere.
    func geometry() -> (NSScreen, CGSize) {
        for s in NSScreen.screens where s.safeAreaInsets.top > 0 {
            if let l = s.auxiliaryTopLeftArea, let r = s.auxiliaryTopRightArea {
                return (s, CGSize(width: s.frame.width - l.width - r.width, height: s.safeAreaInsets.top))
            }
        }
        let s = NSScreen.main ?? NSScreen.screens[0]
        return (s, CGSize(width: 0, height: NSStatusBar.system.thickness))
    }

    func build() {
        let (screen, notch) = geometry()
        let totalW = maxWidth + 2 * ear + 60 // room for the shadow
        let frame = NSRect(x: screen.frame.midX - totalW / 2, y: screen.frame.maxY - maxHeight, width: totalW, height: maxHeight)
        if window == nil {
            window = KeyPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.level = .popUpMenu
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            window.isMovable = false
            window.hidesOnDeactivate = false
            window.delegate = self
        }
        window.setFrame(frame, display: false)
        window.contentView = FirstMouseHostingView(rootView: PanelView(model: model, notch: notch))
        self.screen = screen
        self.notch = notch
    }

    func toggle(_ name: String) {
        if model.open && model.name == name { hide() } else { show(name) }
    }

    /// hover: opened by pointing at the chip. Leaves keyboard focus where it is,
    /// and counts the pointer as inside from the start.
    func show(_ name: String, hover: Bool = false) {
        hideWork?.cancel()
        if model.open && model.name == name { return }
        let switching = model.open && model.name != name
        if window == nil || !window.isVisible { build() }
        model.load(name)
        // start on the first row so arrows / return work at once
        model.selection = model.rows.isEmpty ? nil : 0
        window.orderFrontRegardless()
        if !hover { window.makeKey() }
        pointerWasInside = hover || pointerInside()
        pointerLeftAt = nil
        if !switching {
            // Grow around the content, not ahead of it: with nothing cached yet (a
            // command panel's first open) wait for the first answer, briefly.
            var opened = false
            let open = { [weak self] in
                guard let self, !opened else { return }
                opened = true
                self.model.onFirstDoc = nil
                // one layout pass first, so contentHeight is measured
                DispatchQueue.main.async {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                        self.model.open = true
                        self.model.wide = true
                    }
                }
            }
            if model.hasContent(name) {
                open()
            } else {
                model.onFirstDoc = open
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: open)
            }
        }
        // keep the content fresh while it's showing (a SwiftUI Timer.publish stalled here)
        if refreshTimer == nil {
            let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in self?.model.refresh() }
            RunLoop.main.add(t, forMode: .common)
            refreshTimer = t
        }
        if pointerTimer == nil {
            let t = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in self?.trackPointer() }
            RunLoop.main.add(t, forMode: .common)
            pointerTimer = t
        }
        if clickMonitor == nil {
            clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                self?.hide()
            }
        }
        if keyMonitor == nil {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
                self?.key(e) == true ? nil : e
            }
        }
    }

    func hide() {
        guard model.open else { return }
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
        refreshTimer?.invalidate()
        refreshTimer = nil
        pointerTimer?.invalidate()
        pointerTimer = nil
        // Both start together, but the width pulls in faster: it has less distance
        // to cover relative to its size, and at an equal pace the panel flattens
        // into a wide strip that reads as spreading, not shrinking.
        withAnimation(.spring(response: 0.18, dampingFraction: 1)) { model.wide = false }
        withAnimation(.spring(response: 0.2, dampingFraction: 1)) { model.open = false }
        let work = DispatchWorkItem { [weak self] in self?.window.orderOut(nil) }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    func perform(_ row: RowItem) {
        guard let action = row.action else { return }
        model.run(action)
        if row.close != false { hide() }
    }

    /// Whether the pointer is over the open panel (its bounding box, in screen coordinates).
    func pointerInside() -> Bool {
        guard let screen else { return false }
        let p = NSEvent.mouseLocation
        let w = model.width + 2 * ear
        let h = max(model.contentHeight, notch.height)
        let rect = NSRect(x: screen.frame.midX - w / 2, y: screen.frame.maxY - h, width: w, height: h)
        return rect.contains(p)
    }

    // Close shortly after the pointer leaves, once it has been inside (a panel
    // opened from the keyboard with the pointer elsewhere stays open).
    func trackPointer() {
        guard model.open else { return }
        if pointerInside() {
            pointerWasInside = true
            pointerLeftAt = nil
        } else if pointerWasInside {
            if pointerLeftAt == nil { pointerLeftAt = Date() }
            if Date().timeIntervalSince(pointerLeftAt!) > 0.35 { hide() }
        }
    }

    func key(_ e: NSEvent) -> Bool {
        let rows = model.rows
        let n = rows.count
        let name: String? = switch e.keyCode {
        case 49: "space"
        case 123: "left"
        case 124: "right"
        default: e.charactersIgnoringModifiers?.lowercased()
        }
        if let b = model.buttons.first(where: { $0.key != nil && $0.key == name }) {
            model.run(b.action)
            if b.close == true { hide() }
            return true
        }
        switch e.keyCode {
        case 53: hide()                                                                     // esc
        case 125: if n > 0 { model.selection = min((model.selection ?? -1) + 1, n - 1) }   // down
        case 126: if n > 0 { model.selection = max((model.selection ?? n) - 1, 0) }        // up
        case 36, 76: if let i = model.selection, i < n { perform(rows[i]) }                // return
        default: return false
        }
        return true
    }

    func windowDidResignKey(_ notification: Notification) { hide() }
}

// MARK: - Main

try? FileManager.default.createDirectory(atPath: contentDir, withIntermediateDirectories: true)
let args = Array(CommandLine.arguments.dropFirst())
let request = args.joined(separator: " ")
let lockFD = open(lockPath, O_CREAT | O_RDWR, 0o644)
if flock(lockFD, LOCK_EX | LOCK_NB) != 0 {
    // already resident: hand it the request
    if !request.isEmpty {
        DistributedNotificationCenter.default().postNotificationName(requestName, object: request, userInfo: nil, deliverImmediately: true)
    }
    exit(0)
}

func handle(_ request: String) {
    let parts = request.split(separator: " ").map(String.init)
    switch parts.first {
    case "toggle" where parts.count == 2: Panel.shared.toggle(parts[1])
    case "show" where parts.count >= 2: Panel.shared.show(parts[1], hover: parts.dropFirst(2).contains("--hover"))
    case "prefetch" where parts.count == 2: Panel.shared.model.prefetch(parts[1])
    case "hide": Panel.shared.hide()
    default: break
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
DistributedNotificationCenter.default().addObserver(forName: requestName, object: nil, queue: .main) { note in
    if let r = note.object as? String { handle(r) }
}
NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in
    Panel.shared.hide() // the next show rebuilds for the new layout
}
if !request.isEmpty {
    DispatchQueue.main.async { handle(request) }
}
app.run()
