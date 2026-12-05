import AppKit
import SwiftTerm
import Testing

@MainActor
struct TerminalRedrawTests {
    @Test func resizingDuringSynchronizedOutputKeepsDrawingThePreviousFrame() throws {
        _ = NSApplication.shared
        let terminal = TerminalView(frame: NSRect(x: 0, y: 0, width: 400, height: 240))
        let emulator = terminal.getTerminal()
        let home = "\u{1b}[H"
        let erase = "\u{1b}[J"
        let previous = "\u{1b}[41mBefore resize\u{1b}[0m"
        let replacement = "\u{1b}[42mAfter resize\u{1b}[0m"
        let blank = try pixels(in: terminal)
        terminal.feed(text: home + previous)
        let original = try pixels(in: terminal)
        #expect(original != blank)
        let originalColumns = emulator.cols
        let originalRows = emulator.rows

        // Codex sends its clear and the completed repaint in separate PTY reads.
        terminal.feed(text: "\u{1b}[?2026h" + home + erase)
        terminal.setFrameSize(NSSize(width: 320, height: 200))
        #expect(emulator.synchronizedOutputActive)
        #expect(emulator.cols < originalColumns)
        #expect(emulator.rows < originalRows)
        #expect(try pixels(in: terminal) == original)

        terminal.feed(text: home + replacement)
        #expect(try pixels(in: terminal) == original)
        terminal.feed(text: "\u{1b}[?2026l")
        #expect(!emulator.synchronizedOutputActive)
        let finished = try pixels(in: terminal)
        #expect(finished != original)

        terminal.feed(text: home + erase)
        #expect(try pixels(in: terminal) == blank)
    }

    private func pixels(in terminal: TerminalView) throws -> Data {
        // Draw the top-left of the viewport as AppKit would when invalidating it.
        let width = 200
        let height = 32
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width,
                                                   pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
                                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                                   bytesPerRow: 0, bitsPerPixel: 0))
        let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        let y = terminal.bounds.maxY - CGFloat(height)
        context.cgContext.translateBy(x: 0, y: -y)
        terminal.draw(NSRect(x: 0, y: y, width: CGFloat(width), height: CGFloat(height)))
        return try #require(bitmap.representation(using: .png, properties: [:]))
    }
}
