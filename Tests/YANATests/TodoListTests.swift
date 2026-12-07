import AppKit
import Testing
@testable import YANA

/// A real list in a window that's never shown: how long tasks wrap, and how deleted ones come back
@MainActor
struct TodoListTests {
    private let long = "Call the dentist about moving the cleaning to the week after next, and ask about the bill"

    /// A list in a narrow window, laid out
    private func show(_ list: TodoList, width: CGFloat = 260) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: 400), styleMask: [.titled],
                              backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = list
        list.apply(Look(textSize: 14, sticky: false))
        settle(list)
        return window
    }

    /// Lays the list out until it stays put: a task's height follows from the width a first pass gives it
    private func settle(_ list: TodoList) {
        for _ in 0..<4 {
            list.needsLayout = true
            list.layoutSubtreeIfNeeded()
        }
    }

    private func rows(in view: NSView) -> [ToDoRow] {
        view.subviews.flatMap { ($0 as? ToDoRow).map { [$0] } ?? rows(in: $0) }
    }

    private func row(_ text: String, in list: TodoList) -> ToDoRow? {
        rows(in: list).first { $0.item.text == text }
    }

    /// How far below the top of its row a view's middle is
    private func fromTop(_ view: NSView, in row: ToDoRow) -> CGFloat {
        row.isFlipped ? view.frame.midY : row.bounds.height - view.frame.midY
    }

    @Test func aLongTaskWrapsWithItsCheckboxOnTheFirstLine() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: long), ToDo(text: "Eggs", done: true)])
        _ = show(list)
        let short = try #require(row("Milk", in: list))
        let tall = try #require(row(long, in: list))
        let line = TaskField.lineHeight(short.field.font)

        // One line for the short task, and at least three for the long one in a note this narrow
        #expect(short.field.frame.height < line * 1.5)
        #expect(tall.field.frame.height >= line * 3)
        #expect(tall.frame.height >= short.frame.height + line * 2)
        // The text has all the height it asks for at its width, so none of it is cut off
        #expect(tall.field.frame.height >= tall.field.intrinsicContentSize.height)
        #expect(tall.field.frame.width > 100)

        // The checkbox is as far from the top of a tall task as of a short one: on the first line, not in the middle
        #expect(abs(fromTop(tall.checkbox, in: tall) - fromTop(short.checkbox, in: short)) < 1)
        #expect(fromTop(tall.checkbox, in: tall) < line)

        // The tasks follow one another without overlapping
        let frames = rows(in: list).map { $0.convert($0.bounds, to: list) }.sorted { $0.minY < $1.minY }
        #expect(frames.count == 3)
        for (one, next) in zip(frames, frames.dropFirst()) {
            #expect(one.maxY <= next.minY + 0.5)
        }
    }

    @Test func theDeleteButtonStaysClearOfTheScrollBar() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: long, done: true), ToDo(text: "Eggs", done: true)])
        _ = show(list)
        let milk = try #require(row("Milk", in: list))
        let tall = try #require(row(long, in: list))
        let eggs = try #require(row("Eggs", in: list))
        // Only a checked task has one
        #expect(milk.deleteButton.isHidden)
        #expect(!eggs.deleteButton.isHidden)

        // A scroll bar shows over the list's right edge, and takes the clicks there. The × is left of the wider kind,
        // with room between them.
        let scrollBar = max(NSScroller.scrollerWidth(for: .regular, scrollerStyle: .overlay),
                            NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy))
        for row in [tall, eggs] {
            let button = row.deleteButton.convert(row.deleteButton.bounds, to: list)
            #expect(button.maxX <= list.bounds.maxX - scrollBar - 6)
            // Big enough to click, and the task's text ends before it
            #expect(button.width >= 20)
            #expect(button.height >= 12)
            #expect(row.field.frame.maxX <= row.deleteButton.frame.minX)
        }
        // On the first line of a task that wraps, level with its checkbox
        #expect(tall.field.frame.height >= TaskField.lineHeight(tall.field.font) * 3)
        #expect(abs(tall.deleteButton.frame.midY - tall.checkbox.frame.midY) < 0.5)
    }

    @Test func aTaskWrapsAgainWhenTheNoteIsMadeWider() throws {
        let list = TodoList(items: [ToDo(text: long)])
        let window = show(list)
        let tall = try #require(row(long, in: list))
        let narrow = tall.frame.height
        window.setContentSize(NSSize(width: 900, height: 400))
        settle(list)
        #expect(tall.frame.height < narrow)
        #expect(tall.field.frame.height < TaskField.lineHeight(tall.field.font) * 1.5)
    }

    @Test func aTaskGrowsAsItsTypedPastTheEndOfTheLine() throws {
        let list = TodoList(items: [ToDo(text: "Milk")])
        let window = show(list)
        let milk = try #require(row("Milk", in: list))
        let before = milk.frame.height
        #expect(window.makeFirstResponder(milk.field))
        let editor = try #require(milk.field.currentEditor() as? NSTextView)
        editor.insertText(" and a great many other things that won't fit on one line of a narrow note",
                          replacementRange: NSRange(location: 4, length: 0))
        settle(list)
        #expect(milk.frame.height >= before + TaskField.lineHeight(milk.field.font))
        #expect(milk.field.currentEditor() != nil)
        #expect(list.note.items.map(\.text)
            == ["Milk and a great many other things that won't fit on one line of a narrow note"])
    }

    @Test func undoPutsADeletedTaskBackWhereItWas() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "Eggs", done: true), ToDo(text: "Bread")])
        _ = show(list)
        var changes = 0
        list.onChange = { changes += 1 }
        list.delete(try #require(row("Eggs", in: list)))
        #expect(list.note.items.map(\.text) == ["Milk", "Bread"])
        #expect(changes == 1)

        list.undo.undo()
        #expect(list.note.items.map(\.shown) == ["[ ] Milk", "[x] Eggs", "[ ] Bread"])
        list.undo.redo()
        #expect(list.note.items.map(\.text) == ["Milk", "Bread"])
        list.undo.undo()
        #expect(list.note.items.map(\.text) == ["Milk", "Eggs", "Bread"])
        #expect(changes == 4)
    }

    @Test func undoBringsBackATaskEmptiedToDeleteItAsItWas() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "Eggs")])
        let window = show(list)
        let eggs = try #require(row("Eggs", in: list))
        #expect(window.makeFirstResponder(eggs.field))
        let editor = try #require(eggs.field.currentEditor() as? NSTextView)
        editor.insertText("", replacementRange: NSRange(location: 0, length: 4))
        #expect(list.note.items.map(\.text) == ["Milk"])

        // Clicking away ends its editing, and the empty task is deleted a turn later
        #expect(window.makeFirstResponder(nil))
        list.delete(eggs)
        #expect(rows(in: list).count == 1)

        list.undo.undo()
        #expect(list.note.items.map(\.text) == ["Milk", "Eggs"])
        #expect(row("Eggs", in: list)?.field.stringValue == "Eggs")
    }

    // MARK: Highlights

    /// Picks a menu item as a click would. In the app each click is its own event, so its own step to undo. A test
    /// never turns the run loop, which is what ends an event's undo group, so the test makes the groups itself (with
    /// `groupsByEvent` off, or they'd sit inside the event's one group).
    private func choose(_ title: String, for row: ToDoRow, in list: TodoList) throws {
        let menu = list.menu(for: row)
        let index = try #require(menu.items.firstIndex { $0.title == title })
        list.undo.beginUndoGrouping()
        menu.performActionForItem(at: index)
        list.undo.endUndoGrouping()
    }

    @Test func aRightClickHighlightsATask() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "Eggs")])
        _ = show(list)
        let milk = try #require(row("Milk", in: list))
        var changes = 0
        list.onChange = { changes += 1 }
        list.undo.groupsByEvent = false

        let menu = list.menu(for: milk)
        #expect(menu.items.map(\.title) == ["Highlight", "Yellow", "Green", "Blue", "Purple", "Pink", "Orange",
                                            "Remove Highlight"])
        #expect(menu.items.allSatisfy { $0.state == .off })
        #expect(menu.items.last?.action == nil)

        try choose("Green", for: milk, in: list)
        #expect(list.note.items.map(\.highlight) == [.green, nil])
        #expect(changes == 1)
        // The menu ticks the task's color, and can take it off
        let again = list.menu(for: milk)
        #expect(again.items.filter { $0.state == .on }.map(\.title) == ["Green"])
        #expect(again.items.last?.action != nil)
        // The same color again is no change, and nothing to undo
        again.performActionForItem(at: try #require(again.items.firstIndex { $0.title == "Green" }))
        #expect(changes == 1)

        try choose("Pink", for: milk, in: list)
        #expect(list.note.items.map(\.highlight) == [.pink, nil])
        list.undo.undo()
        #expect(list.note.items.map(\.highlight) == [.green, nil])
        list.undo.undo()
        #expect(list.note.items.map(\.highlight) == [nil, nil])
        list.undo.redo()
        #expect(list.note.items.map(\.highlight) == [.green, nil])

        try choose("Remove Highlight", for: milk, in: list)
        #expect(list.note.items.map(\.highlight) == [nil, nil])
        #expect(list.undo.undoActionName == "Remove Highlight")
    }

    @Test func aTaskBeingEditedShowsTheColorsAboveCutCopyAndPaste() throws {
        let list = TodoList(items: [ToDo(text: "Milk", highlight: .blue)])
        let window = show(list)
        let milk = try #require(row("Milk", in: list))
        #expect(window.makeFirstResponder(milk.field))
        let editor = try #require(milk.field.currentEditor() as? NSTextView)
        let editing = NSMenu()
        editing.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "")
        let event = try #require(NSEvent.mouseEvent(with: .rightMouseDown, location: .zero, modifierFlags: [],
                                                    timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                                    eventNumber: 0, clickCount: 1, pressure: 1))
        let menu = try #require(milk.field.textView(editor, menu: editing, for: event, at: 0))
        #expect(menu.items.map(\.title) == ["Highlight", "Yellow", "Green", "Blue", "Purple", "Pink", "Orange",
                                            "Remove Highlight", "", "Cut"])
        #expect(menu.items.filter { $0.state == .on }.map(\.title) == ["Blue"])
    }

    @Test func aHighlightFromAnotherDeviceLeavesTheTaskBeingEditedAlone() throws {
        let milk = ToDo(text: "Milk"), eggs = ToDo(text: "Eggs")
        let list = TodoList(items: [milk, eggs])
        let window = show(list)
        let edited = try #require(row("Milk", in: list))
        #expect(window.makeFirstResponder(edited.field))
        let editor = try #require(edited.field.currentEditor() as? NSTextView)
        editor.setSelectedRange(NSRange(location: 2, length: 0))

        var yellow = milk
        yellow.highlight = .yellow
        yellow.highlightChanged = Date()
        list.show([yellow, eggs])
        // Still being edited, with the cursor where it was, and now yellow
        #expect(edited.field.currentEditor() === editor)
        #expect(editor.selectedRange() == NSRange(location: 2, length: 0))
        #expect(list.note.items.map(\.highlight) == [.yellow, nil])
    }

    @Test func aHighlightDrawsItsLine() throws {
        let list = TodoList(items: [ToDo(text: "Milk", highlight: .orange), ToDo(text: "Eggs")])
        _ = show(list)
        let milk = try #require(row("Milk", in: list))
        // The whole line, number and all
        #expect(milk.highlightFrame.minX < milk.checkbox.frame.minX)
        #expect(milk.highlightFrame.maxX == milk.bounds.maxX)
        #expect(milk.highlightFrame.height > milk.field.frame.height - 2)

        // Each color is see-through in light and dark mode, and solid on a sticky note
        let plain = Look(textSize: 14, sticky: false), sticky = Look(textSize: 14, sticky: true)
        for color in Highlight.allCases {
            for name in [NSAppearance.Name.aqua, .darkAqua] {
                var alpha: CGFloat = 0
                NSAppearance(named: name)?.performAsCurrentDrawingAppearance {
                    alpha = plain.color(of: color).usingColorSpace(.sRGB)?.alphaComponent ?? 0
                }
                #expect(alpha > 0.2 && alpha < 0.6)
            }
            #expect(sticky.color(of: color).usingColorSpace(.sRGB)?.alphaComponent == 1)
        }
    }

    // MARK: Holding and dragging

    /// A mouse event at `point` in `window`
    private func mouse(_ type: NSEvent.EventType, at point: NSPoint, in window: NSWindow) throws -> NSEvent {
        try #require(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                                        timestamp: ProcessInfo.processInfo.systemUptime,
                                        windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                                        clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1))
    }

    /// Hands `TodoList.track` the mouse events one at a time, as the mouse would, and notes whether the task glows
    /// each time the list waits for the next
    private final class Mouse {
        var events: [NSEvent]
        var glowing: [Bool] = []
        var lifted: [Bool] = []

        init(_ events: [NSEvent]) {
            self.events = events
        }

        @MainActor func next(watching row: ToDoRow) -> NSEvent? {
            glowing.append(row.isGlowing)
            lifted.append(row.isLifted)
            return events.isEmpty ? nil : events.removeFirst()
        }
    }

    /// The middle of a task's text, in its window
    private func middle(of row: ToDoRow) -> NSPoint {
        row.convert(NSPoint(x: row.field.frame.midX, y: row.field.frame.midY), to: nil)
    }

    /// How opaque a view's drawing is at a point in it
    private func opacity(at point: NSPoint, in view: NSView) throws -> CGFloat {
        let rep = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: rep)
        let scale = CGFloat(rep.pixelsWide) / view.bounds.width
        // The picture's rows go down from the top
        let y = view.isFlipped ? point.y : view.bounds.height - point.y
        return rep.colorAt(x: Int(point.x * scale), y: Int(y * scale))?.alphaComponent ?? 0
    }

    @Test func aTaskGlowsWhileItsHeld() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "Eggs", highlight: .green), ToDo(text: "Bread")])
        _ = show(list)
        let eggs = try #require(row("Eggs", in: list))
        #expect(!eggs.isGlowing)

        eggs.isGrabbed = true
        #expect(eggs.isGlowing)
        // Behind the checkbox and the text
        let glow = try #require(eggs.subviews.first as? GrabGlow)
        // The outline runs round the highlight, and the glow spreads past the task's top and bottom
        #expect(glow.convert(glow.outline, to: eggs) == eggs.highlightFrame)
        #expect(glow.frame.minY < eggs.bounds.minY && glow.frame.maxY > eggs.bounds.maxY)
        // It takes no clicks: a click on the task still goes to the task, so it can be dragged
        let text = eggs.convert(NSPoint(x: eggs.field.frame.midX, y: eggs.field.frame.midY), to: eggs.superview)
        #expect(eggs.hitTest(text) === eggs)
        // In front of the tasks either side, so the glow shows over them
        for other in rows(in: list) where other !== eggs {
            #expect((other.layer?.zPosition ?? 0) < (eggs.layer?.zPosition ?? 0))
        }

        // It glows past the outline, and leaves the middle of the task clear
        let outline = glow.outline
        let past = try opacity(at: NSPoint(x: outline.midX, y: outline.maxY + GrabGlow.spread / 2), in: glow)
        let inside = try opacity(at: NSPoint(x: outline.midX, y: outline.midY), in: glow)
        #expect(past > 0.1)
        #expect(inside < 0.05)

        eggs.isGrabbed = false
        #expect(!eggs.isGlowing)
        #expect((eggs.layer?.zPosition ?? 0) == 0)
    }

    @Test func aClickOnATaskGlowsUntilTheMouseComesUpAndThenEditsIt() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "Eggs")])
        let window = show(list)
        let milk = try #require(row("Milk", in: list))
        let point = middle(of: milk)
        let hand = Mouse([try mouse(.leftMouseUp, at: point, in: window)])
        list.track(milk, from: try mouse(.leftMouseDown, at: point, in: window)) { hand.next(watching: milk) }

        // It glowed while the mouse was down, without the tint a drag gives it
        #expect(hand.glowing == [true])
        #expect(hand.lifted == [false])
        // Then it's being edited, and doesn't glow
        #expect(milk.field.currentEditor() != nil)
        #expect(!milk.isGlowing)
        #expect(!list.isDragging)
    }

    @Test func aDraggedTaskGlowsUntilItsDropped() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "Eggs"), ToDo(text: "Bread")])
        let window = show(list)
        let milk = try #require(row("Milk", in: list))
        let bread = try #require(row("Bread", in: list))
        let start = middle(of: milk)
        // Below the middle of the last task
        let end = bread.convert(NSPoint(x: bread.field.frame.midX, y: bread.isFlipped ? bread.bounds.maxY - 1 : 1),
                                to: nil)
        let hand = Mouse([try mouse(.leftMouseDragged, at: start, in: window),
                          try mouse(.leftMouseDragged, at: end, in: window),
                          try mouse(.leftMouseUp, at: end, in: window)])
        list.track(milk, from: try mouse(.leftMouseDown, at: start, in: window)) { hand.next(watching: milk) }

        #expect(list.note.items.map(\.text) == ["Eggs", "Bread", "Milk"])
        // It glowed from the press, and was tinted too once it moved
        #expect(hand.glowing == [true, true, true])
        #expect(hand.lifted == [false, false, true])
        // Once it's dropped it's back as it was, and not being edited
        #expect(!milk.isGlowing)
        #expect(!milk.isLifted)
        #expect((milk.layer?.zPosition ?? 0) == 0)
        #expect(milk.field.currentEditor() == nil)
    }

    @Test func aTaskThatNeverHadAnythingInItJustGoes() throws {
        let list = TodoList(items: [ToDo(text: "Milk"), ToDo(text: "")])
        _ = show(list)
        list.delete(try #require(row("", in: list)))
        #expect(rows(in: list).count == 1)
        #expect(!list.undo.canUndo)
    }

    // MARK: Return, Option-Return and pasting lines

    /// The field for adding a task, which isn't in a task's row
    private func addField(in view: NSView) -> TaskField? {
        for subview in view.subviews {
            if let field = subview as? TaskField, !(field.superview is ToDoRow) { return field }
            if let field = addField(in: subview) { return field }
        }
        return nil
    }

    /// Pastes text where the cursor is, as ⌘V does
    private func paste(_ text: String, into editor: NSTextView) {
        let board = NSPasteboard.general
        board.clearContents()
        board.setString(text, forType: .string)
        editor.paste(nil)
    }

    /// Lets the run loop turn, which runs what was put off until the event in hand is done
    private func turn() {
        let done = Date().addingTimeInterval(0.1)
        while Date() < done {
            RunLoop.current.run(mode: .default, before: done)
        }
    }

    @Test func returnInTheMiddleOfAHighlightedTaskHighlightsBothHalves() throws {
        let list = TodoList(items: [ToDo(text: "Buy milk and eggs", done: true, highlight: .green)])
        let window = show(list)
        let task = try #require(row("Buy milk and eggs", in: list))
        #expect(window.makeFirstResponder(task.field))
        let editor = try #require(task.field.currentEditor() as? NSTextView)
        editor.setSelectedRange(NSRange(location: 8, length: 0))
        editor.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        #expect(list.note.items.map(\.text) == ["Buy milk", "and eggs"])
        #expect(list.note.items.map(\.highlight) == [.green, .green])
        #expect(list.note.items.map(\.done) == [true, true])
    }

    @Test func optionReturnInATaskWorksLikeReturn() throws {
        let list = TodoList(items: [ToDo(text: "Buy milk and eggs")])
        let window = show(list)
        let task = try #require(row("Buy milk and eggs", in: list))
        #expect(window.makeFirstResponder(task.field))
        let editor = try #require(task.field.currentEditor() as? NSTextView)
        editor.setSelectedRange(NSRange(location: 8, length: 0))
        editor.doCommand(by: #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)))
        #expect(list.note.items.map(\.text) == ["Buy milk", "and eggs"])
        #expect(!list.note.items.contains { $0.text.contains("\n") })
    }

    @Test func linesPastedIntoAddATaskMakeATaskEach() throws {
        let list = TodoList(items: [ToDo(text: "Milk")])
        let window = show(list)
        let add = try #require(addField(in: list))
        #expect(window.makeFirstResponder(add))
        let editor = try #require(add.currentEditor() as? NSTextView)
        paste("Eggs\n  Bread \n\nJam\n", into: editor)
        editor.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        #expect(list.note.items.map(\.text) == ["Milk", "Eggs", "Bread", "Jam"])
        #expect(add.stringValue.isEmpty)

        // Saved as a text file, it opens as the same list
        let file = Note.opened(fromText: list.note.plainText)
        #expect(file.kind == .list)
        #expect(file.items.map(\.text) == ["Milk", "Eggs", "Bread", "Jam"])
    }

    @Test func linesPastedIntoATaskMakeATaskEachBelowIt() throws {
        let list = TodoList(items: [ToDo(text: "Milk", highlight: .yellow), ToDo(text: "Bread")])
        var changes = 0
        list.onChange = { changes += 1 }
        let window = show(list)
        let milk = try #require(row("Milk", in: list))
        #expect(window.makeFirstResponder(milk.field))
        let editor = try #require(milk.field.currentEditor() as? NSTextView)
        editor.setSelectedRange(NSRange(location: 4, length: 0))
        paste(", 2%\nEggs\n Butter", into: editor)
        // Once the paste is done with
        turn()
        #expect(list.note.items.map(\.text) == ["Milk, 2%", "Eggs", "Butter", "Bread"])
        #expect(list.note.items.map(\.highlight) == [.yellow, .yellow, .yellow, nil])
        #expect(changes >= 2)

        // The cursor is where the paste left it: after “Butter”, still being typed in
        let butter = try #require(row("Butter", in: list))
        let editing = try #require(butter.field.currentEditor() as? NSTextView)
        #expect(editing.selectedRange() == NSRange(location: 6, length: 0))
        editing.insertText(" and jam", replacementRange: editing.selectedRange())
        #expect(list.note.items.map(\.text) == ["Milk, 2%", "Eggs", "Butter and jam", "Bread"])
    }

    @Test func showingAnotherDevicesChangesKeepsTheRowsOfTasksStillThere() throws {
        let items = (1...60).map { ToDo(text: "Task \($0)") }
        let list = TodoList(items: items)
        _ = show(list)
        var before: [UUID: ToDoRow] = [:]
        for row in rows(in: list) { before[row.item.id] = row }

        // Another device turned the list upside down, deleted one, added one and changed one
        var changed = Array(items.reversed())
        changed.remove(at: 10)
        changed.insert(ToDo(text: "New"), at: 5)
        changed[0].text = "Task 60, changed"
        list.show(changed)
        #expect(list.note.items.map(\.text) == changed.map(\.text))
        #expect(rows(in: list).count == changed.count)
        for row in rows(in: list) where row.item.text != "New" {
            #expect(before[row.item.id] === row)
        }

        // And back again
        list.show(items)
        #expect(list.note.items.map(\.text) == items.map(\.text))
    }
}
