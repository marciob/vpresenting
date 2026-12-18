// vPresenting: a floating camera bubble for screen recordings.
// The bubble stays above all windows. Drag it to move. It snaps to the screen edges.
// Hover it to see the controls: three shapes, smaller, bigger, close.
// Scroll or pinch on the bubble to change the size too.

import AppKit
import AVFoundation

// MARK: - Settings

enum BubbleShape: Int, CaseIterable { case circle, rounded, wide }

enum Settings {
    static let defaults = UserDefaults.standard
    static let minWidth: CGFloat = 210
    static let maxWidth: CGFloat = 900

    static var shape: BubbleShape {
        get { BubbleShape(rawValue: defaults.integer(forKey: "shape")) ?? .circle }
        set { defaults.set(newValue.rawValue, forKey: "shape") }
    }
    static var width: CGFloat {
        get { let v = defaults.double(forKey: "width"); return v > 0 ? CGFloat(v) : 240 }
        set { defaults.set(Double(newValue), forKey: "width") }
    }
    static var origin: NSPoint? {
        get {
            guard defaults.object(forKey: "x") != nil else { return nil }
            return NSPoint(x: defaults.double(forKey: "x"), y: defaults.double(forKey: "y"))
        }
        set {
            defaults.set(Double(newValue?.x ?? 0), forKey: "x")
            defaults.set(Double(newValue?.y ?? 0), forKey: "y")
        }
    }
}

func bubbleSize(width: CGFloat, shape: BubbleShape) -> NSSize {
    let w = min(max(width, Settings.minWidth), Settings.maxWidth).rounded()
    switch shape {
    case .circle, .rounded: return NSSize(width: w, height: w)
    case .wide: return NSSize(width: w, height: (w * 9 / 16).rounded())
    }
}

func cornerRadius(for size: NSSize, shape: BubbleShape) -> CGFloat {
    let side = min(size.width, size.height)
    switch shape {
    case .circle: return side / 2
    case .rounded: return side * 0.18
    case .wide: return side * 0.12
    }
}

// MARK: - Toolbar buttons (drawn by hand, no icon set)

final class GlyphButton: NSView {
    enum Glyph { case shape(BubbleShape), minus, plus, close }

    let glyph: Glyph
    var selected = false { didSet { needsDisplay = true } }
    var hovered = false { didSet { needsDisplay = true } }
    var action: (() -> Void)?

    init(_ glyph: Glyph) {
        self.glyph = glyph
        super.init(frame: NSRect(x: 0, y: 0, width: 26, height: 26))
    }
    required init?(coder: NSCoder) { fatalError() }

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false }
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { action?() }
    }

    override func draw(_ dirtyRect: NSRect) {
        if hovered || selected {
            NSColor.white.withAlphaComponent(selected ? 0.22 : 0.12).setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 7, yRadius: 7).fill()
        }
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        NSColor.white.setStroke()
        NSColor.white.setFill()
        let path: NSBezierPath
        switch glyph {
        case .shape(.circle):
            path = NSBezierPath(ovalIn: NSRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12))
        case .shape(.rounded):
            path = NSBezierPath(roundedRect: NSRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12), xRadius: 3, yRadius: 3)
        case .shape(.wide):
            path = NSBezierPath(roundedRect: NSRect(x: c.x - 8, y: c.y - 4.5, width: 16, height: 9), xRadius: 2, yRadius: 2)
        case .minus:
            path = NSBezierPath()
            path.move(to: NSPoint(x: c.x - 5.5, y: c.y)); path.line(to: NSPoint(x: c.x + 5.5, y: c.y))
        case .plus:
            path = NSBezierPath()
            path.move(to: NSPoint(x: c.x - 5.5, y: c.y)); path.line(to: NSPoint(x: c.x + 5.5, y: c.y))
            path.move(to: NSPoint(x: c.x, y: c.y - 5.5)); path.line(to: NSPoint(x: c.x, y: c.y + 5.5))
        case .close:
            path = NSBezierPath()
            path.move(to: NSPoint(x: c.x - 4.5, y: c.y - 4.5)); path.line(to: NSPoint(x: c.x + 4.5, y: c.y + 4.5))
            path.move(to: NSPoint(x: c.x - 4.5, y: c.y + 4.5)); path.line(to: NSPoint(x: c.x + 4.5, y: c.y - 4.5))
        }
        path.lineWidth = 1.6
        path.lineCapStyle = .round
        if case .shape = glyph, selected { path.fill() } else { path.stroke() }
    }
}

final class Toolbar: NSView {
    var shapeButtons: [GlyphButton] = []
    let minus = GlyphButton(.minus)
    let plus = GlyphButton(.plus)
    let close = GlyphButton(.close)

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor
        shapeButtons = BubbleShape.allCases.map { GlyphButton(.shape($0)) }
        var x: CGFloat = 6
        for b in shapeButtons { b.frame.origin = NSPoint(x: x, y: 4); addSubview(b); x += 28 }
        x += 6
        addDivider(at: x - 4); x += 4
        for b in [minus, plus] { b.frame.origin = NSPoint(x: x, y: 4); addSubview(b); x += 28 }
        x += 6
        addDivider(at: x - 4); x += 4
        close.frame.origin = NSPoint(x: x, y: 4); addSubview(close); x += 28
        setFrameSize(NSSize(width: x + 4, height: 34))
        layer?.cornerRadius = 17
    }
    required init?(coder: NSCoder) { fatalError() }

    private func addDivider(at x: CGFloat) {
        let divider = NSView(frame: NSRect(x: x, y: 9, width: 1, height: 16))
        divider.wantsLayer = true
        divider.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.25).cgColor
        addSubview(divider)
    }

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {}

    func select(_ shape: BubbleShape) {
        for (i, b) in shapeButtons.enumerated() { b.selected = (i == shape.rawValue) }
    }
}

// MARK: - Bubble view

final class BubbleView: NSView {
    let preview: AVCaptureVideoPreviewLayer
    let toolbar = Toolbar()
    let message = NSTextField(wrappingLabelWithString: "")
    var shape: BubbleShape = Settings.shape { didSet { needsLayout = true; toolbar.select(shape) } }

    var onDragEnd: (() -> Void)?
    var onShape: ((BubbleShape) -> Void)?
    var onResize: ((CGFloat, Bool) -> Void)?   // (factor, animate)

    private var dragStartMouse = NSPoint.zero
    private var dragStartOrigin = NSPoint.zero

    init(session: AVCaptureSession) {
        preview = AVCaptureVideoPreviewLayer(session: session)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0.12, alpha: 1).cgColor
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        preview.videoGravity = .resizeAspectFill
        layer?.addSublayer(preview)

        message.textColor = NSColor.white.withAlphaComponent(0.85)
        message.font = .systemFont(ofSize: 12, weight: .medium)
        message.alignment = .center
        message.isHidden = true
        addSubview(message)

        toolbar.alphaValue = 0
        toolbar.select(shape)
        for (i, b) in toolbar.shapeButtons.enumerated() {
            b.action = { [weak self] in self?.onShape?(BubbleShape(rawValue: i)!) }
        }
        toolbar.minus.action = { [weak self] in self?.onResize?(1 / 1.15, true) }
        toolbar.plus.action = { [weak self] in self?.onResize?(1.15, true) }
        toolbar.close.action = { NSApp.terminate(nil) }
        addSubview(toolbar)
    }
    required init?(coder: NSCoder) { fatalError() }

    func showMessage(_ text: String) {
        message.stringValue = text
        message.isHidden = false
        needsLayout = true
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        preview.frame = bounds
        layer?.cornerRadius = cornerRadius(for: bounds.size, shape: shape)
        CATransaction.commit()
        if let conn = preview.connection, conn.isVideoMirroringSupported {
            conn.automaticallyAdjustsVideoMirroring = false
            conn.isVideoMirrored = true
        }
        toolbar.setFrameOrigin(NSPoint(x: (bounds.width - toolbar.frame.width) / 2,
                                       y: (bounds.height - toolbar.frame.height) / 2))
        let m = bounds.insetBy(dx: bounds.width * 0.15, dy: 0)
        message.frame = NSRect(x: m.minX, y: bounds.midY - 30, width: m.width, height: 60)
        window?.invalidateShadow()
    }

    // Hover shows the controls.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { fadeToolbar(to: 1) }
    override func mouseExited(with event: NSEvent) { fadeToolbar(to: 0) }
    private func fadeToolbar(to alpha: CGFloat) {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            toolbar.animator().alphaValue = alpha
        }
    }

    // Drag to move.
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        dragStartMouse = NSEvent.mouseLocation
        dragStartOrigin = window?.frame.origin ?? .zero
    }
    override func mouseDragged(with event: NSEvent) {
        let p = NSEvent.mouseLocation
        window?.setFrameOrigin(NSPoint(x: dragStartOrigin.x + p.x - dragStartMouse.x,
                                       y: dragStartOrigin.y + p.y - dragStartMouse.y))
    }
    override func mouseUp(with event: NSEvent) { onDragEnd?() }

    // Scroll or pinch to resize.
    override func scrollWheel(with event: NSEvent) {
        let dy = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.scrollingDeltaY * 8
        guard dy != 0 else { return }
        onResize?(1 + dy / 300, false)
    }
    override func magnify(with event: NSEvent) {
        onResize?(1 + event.magnification, false)
    }
}

// MARK: - Panel

final class BubblePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = AVCaptureSession()
    var panel: BubblePanel!
    var view: BubbleView!
    let margin: CGFloat = 24

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()

        let size = bubbleSize(width: Settings.width, shape: Settings.shape)
        panel = BubblePanel(contentRect: NSRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        view = BubbleView(session: session)
        view.onDragEnd = { [weak self] in self?.snapToEdges() }
        view.onShape = { [weak self] s in self?.apply(shape: s) }
        view.onResize = { [weak self] f, animate in self?.resize(by: f, animate: animate) }
        panel.contentView = view

        let screen = NSScreen.main?.visibleFrame ?? .zero
        let start = Settings.origin ?? NSPoint(x: screen.maxX - size.width - margin, y: screen.minY + margin)
        panel.setFrameOrigin(start)
        clampToScreen(animate: false)
        panel.orderFrontRegardless()

        startCamera()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit vPresenting", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        NSApp.mainMenu = main
    }

    // MARK: Camera

    func startCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { ok ? self.configureSession() : self.showDenied() }
            }
        default:
            showDenied()
        }
    }

    func showDenied() {
        view.showMessage("Camera access is off.\nSystem Settings > Privacy & Security > Camera")
    }

    func configureSession() {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external],
            mediaType: .video, position: .unspecified)
        let device = discovery.devices.first(where: { $0.deviceType == .builtInWideAngleCamera })
            ?? AVCaptureDevice.default(for: .video)
        guard let device, let input = try? AVCaptureDeviceInput(device: device) else {
            view.showMessage("No camera found.")
            return
        }
        session.beginConfiguration()
        if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
        if session.canAddInput(input) { session.addInput(input) }
        session.commitConfiguration()
        DispatchQueue.global(qos: .userInitiated).async {
            self.session.startRunning()
            DispatchQueue.main.async { self.view.needsLayout = true }
        }
    }

    // MARK: Shape and size

    func apply(shape: BubbleShape) {
        Settings.shape = shape
        view.shape = shape
        setSize(bubbleSize(width: panel.frame.width, shape: shape), animate: true)
    }

    func resize(by factor: CGFloat, animate: Bool) {
        let size = bubbleSize(width: panel.frame.width * factor, shape: Settings.shape)
        Settings.width = size.width
        setSize(size, animate: animate)
    }

    /// Changes the size and keeps the side that is nearest to the screen edge in place,
    /// so a bubble in a corner stays in that corner.
    func setSize(_ size: NSSize, animate: Bool) {
        let f = panel.frame
        let screen = screenFrame()
        var r = NSRect(origin: f.origin, size: size)
        if f.midX > screen.midX { r.origin.x = f.maxX - size.width }
        if f.midY > screen.midY { r.origin.y = f.maxY - size.height }
        r = clamp(r, in: screen)
        panel.setFrame(r, display: true, animate: animate)
        Settings.origin = r.origin
    }

    // MARK: Position

    func screenFrame() -> NSRect {
        (panel.screen ?? NSScreen.main)?.visibleFrame ?? .zero
    }

    func clamp(_ r: NSRect, in s: NSRect) -> NSRect {
        var r = r
        r.origin.x = min(max(r.origin.x, s.minX), s.maxX - r.width)
        r.origin.y = min(max(r.origin.y, s.minY), s.maxY - r.height)
        return r
    }

    func clampToScreen(animate: Bool) {
        panel.setFrame(clamp(panel.frame, in: screenFrame()), display: true, animate: animate)
    }

    /// When the bubble is dropped near an edge, it moves to the standard margin from that edge.
    func snapToEdges() {
        let s = screenFrame()
        var r = panel.frame
        let reach: CGFloat = 90
        if r.minX - s.minX < reach { r.origin.x = s.minX + margin }
        else if s.maxX - r.maxX < reach { r.origin.x = s.maxX - r.width - margin }
        if r.minY - s.minY < reach { r.origin.y = s.minY + margin }
        else if s.maxY - r.maxY < reach { r.origin.y = s.maxY - r.height - margin }
        r = clamp(r, in: s)
        panel.setFrame(r, display: true, animate: true)
        Settings.origin = r.origin
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
