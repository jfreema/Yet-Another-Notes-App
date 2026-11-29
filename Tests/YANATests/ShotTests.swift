import AppKit
import Testing
@testable import YANA

/// Temporary, for this branch only and never for main: draws the note window into PNGs, so a change to how a list
/// looks can be seen without a Mac. Does nothing unless YANA_SCREENSHOTS names the pictures.
@MainActor
struct ShotTests {
    private func all<T: NSView>(_ type: T.Type, in view: NSView) -> [T] {
        view.subviews.flatMap { (($0 as? T).map { [$0] } ?? []) + all(type, in: $0) }
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    private func draw(_ view: NSView, to url: URL) throws {
        let bounds = view.bounds
        let rep = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * 2), pixelsHigh: Int(bounds.height * 2),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = bounds.size
        view.cacheDisplay(in: bounds, to: rep)
        try #require(rep.representation(using: .png, properties: [:])).write(to: url)
    }

    private func capture(_ window: NSWindow, to url: URL) {
        let capture = Process()
        capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        capture.arguments = ["-x", "-o", "-l", String(window.windowNumber), url.path]
        try? capture.run()
        capture.waitUntilExit()
        print("SHOT screencapture \(url.lastPathComponent) ended \(capture.terminationStatus)")
    }

    /// Shows a task as held (the mouse down on it) or dragged
    private func hold(_ row: ToDoRow, dragged: Bool) {
        #if GRAB
        row.isGrabbed = true
        #endif
        if dragged { row.isLifted = true }
    }

    private func letGo(_ row: ToDoRow) {
        #if GRAB
        row.isGrabbed = false
        #endif
        row.isLifted = false
    }

    @Test func shots() throws {
        let env = ProcessInfo.processInfo.environment
        guard let name = env["YANA_SCREENSHOTS"], let dir = env["YANA_SHOTS_DIR"] else { return }
        setvbuf(stdout, nil, _IONBF, 0)
        let out = URL(fileURLWithPath: dir)

        let tasks: [ToDo] = [
            ToDo(text: "Book the campsite", done: true),
            ToDo(text: "Check the tent for holes"),
            ToDo(text: "Buy stove fuel"),
            ToDo(text: "Marshmallows", highlight: .yellow),
            ToDo(text: "Charge the lanterns", done: true),
            ToDo(text: "Print the trail map"),
            ToDo(text: "Pack the first aid kit", highlight: .green),
            ToDo(text: "Fill the water jugs"),
            ToDo(text: "Sunscreen and bug spray"),
            ToDo(text: "Firewood"),
            ToDo(text: "Coffee and the kettle"),
        ]

        for look in ["light", "dark", "sticky"] {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: folder) }
            let store = NoteStore(folder: folder)
            store.save([Note(kind: .list, items: tasks, name: "Camping"), Note(kind: .list, items: [], name: "Errands"),
                        Note(kind: .text, text: "Ideas\n")])
            let controller = NoteWindowController(store: store)
            controller.isSticky = look == "sticky"
            if look != "sticky" {
                controller.window.appearance = NSAppearance(named: look == "dark" ? .darkAqua : .aqua)
            }
            controller.select(0)
            controller.window.setContentSize(NSSize(width: 365, height: 333))
            let list = try #require(controller.notePages[0] as? TodoList)
            for _ in 0..<4 {
                list.needsLayout = true
                controller.window.layoutIfNeeded()
                list.layoutSubtreeIfNeeded()
            }
            spin(0.6)
            let frameView = try #require(controller.window.contentView?.superview)
            let rows = all(ToDoRow.self, in: list)
            let fuel = try #require(rows.first { $0.item.text == "Buy stove fuel" })
            let kit = try #require(rows.first { $0.item.text == "Pack the first aid kit" })

            try draw(frameView, to: out.appendingPathComponent("\(name)-\(look)-plain.png"))

            for (row, label) in [(fuel, "fuel"), (kit, "kit")] {
                hold(row, dragged: false)
                list.layoutSubtreeIfNeeded()
                spin(0.2)
                print("SHOT \(name) \(look) \(label): row \(row.frame), subviews \(row.subviews.map { type(of: $0) })",
                      "z \(row.layer?.zPosition ?? -1)")
                try draw(frameView, to: out.appendingPathComponent("\(name)-\(look)-held-\(label).png"))
                hold(row, dragged: true)
                spin(0.2)
                try draw(frameView, to: out.appendingPathComponent("\(name)-\(look)-dragged-\(label).png"))
                letGo(row)
            }

            // On the screen for real, which composites the layers as the app does
            controller.window.orderFrontRegardless()
            hold(fuel, dragged: false)
            spin(0.5)
            capture(controller.window, to: out.appendingPathComponent("\(name)-\(look)-held-fuel-screen.png"))
            hold(fuel, dragged: true)
            spin(0.3)
            capture(controller.window, to: out.appendingPathComponent("\(name)-\(look)-dragged-fuel-screen.png"))
            letGo(fuel)
            hold(kit, dragged: false)
            spin(0.3)
            capture(controller.window, to: out.appendingPathComponent("\(name)-\(look)-held-kit-screen.png"))
            letGo(kit)
            controller.window.orderOut(nil)
        }
    }
}
