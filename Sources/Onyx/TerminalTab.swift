import AppKit

final class TitleBarButton: NSButton {
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class TerminalTab: NSView {
    let pane: PaneView
    private let selectButton = TitleBarButton()
    private let closeButton = HoverButton(title: "×")
    private let dot = CALayer()
    private var title = ""
    private var selected = false

    var onSelect: ((PaneView) -> Void)?
    var onClose: ((PaneView) -> Void)?

    init(pane: PaneView) {
        self.pane = pane
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        layer?.addSublayer(dot)
        dot.cornerRadius = 2.5

        selectButton.isBordered = false
        selectButton.alignment = .left
        selectButton.setAccessibilityRole(.radioButton)
        selectButton.target = self
        selectButton.action = #selector(selectTapped)
        addSubview(selectButton)

        closeButton.target = self
        closeButton.action = #selector(closeTapped)
        addSubview(closeButton)
        update(selected: false)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        let h = bounds.height
        dot.frame = CGRect(x: 10, y: (h - 5) / 2, width: 5, height: 5)
        closeButton.frame = CGRect(x: bounds.width - 24, y: (h - 18) / 2, width: 18, height: 18)
        selectButton.frame = CGRect(x: 0, y: 0, width: closeButton.frame.minX, height: h)
    }

    func update(selected: Bool) {
        let name = pane.headerTitle
        guard title != name || self.selected != selected else { return }
        title = name
        self.selected = selected
        let style = NSMutableParagraphStyle()
        style.firstLineHeadIndent = 22
        style.lineBreakMode = .byTruncatingMiddle
        selectButton.attributedTitle = NSAttributedString(string: name, attributes: [
            .font: Theme.ui(11.5, selected ? .semibold : .medium),
            .foregroundColor: selected ? Theme.headerTextFocused : Theme.headerText,
            .paragraphStyle: style,
        ])
        selectButton.toolTip = name
        selectButton.setAccessibilityLabel(name)
        selectButton.setAccessibilityValue(selected ? 1 : 0)
        closeButton.toolTip = "Close \(name)"
        closeButton.setAccessibilityLabel("Close \(name)")
        layer?.backgroundColor = (selected ? Theme.borderIdle : Theme.divider).cgColor
        dot.backgroundColor = (selected ? Theme.accent : Theme.dotIdle).cgColor
    }

    @objc private func selectTapped() { onSelect?(pane) }
    @objc private func closeTapped() { onClose?(pane) }
}
