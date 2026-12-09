import SwiftTerm
import UIKit

/// The toolbar above the keyboard: keys a phone keyboard lacks (Esc, Ctrl, Tab, arrows,
/// common symbols) and a key that really hides the keyboard. Replaces SwiftTerm's own
/// accessory, whose last key swapped in a function-key keyboard instead of hiding.
final class KeyBar: UIInputView {
    private weak var session: Session?
    private let ctrlButton = UIButton(type: .system)

    private let primaryRow = KeyRow()
    private let secondaryRow = KeyRow()
    private let paste = UIButton(type: .system)
    private let hide = UIButton(type: .system)
    private lazy var pasteBeforeHide = paste.trailingAnchor.constraint(equalTo: hide.leadingAnchor, constant: -6)
    private lazy var pasteAtEdge = paste.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6)
    private lazy var secondaryTop = secondaryRow.topAnchor.constraint(equalTo: primaryRow.topAnchor)
    private var toolbarHeight = KeyRow.rowHeight
    private var secondRowKeys = [UIView]()
    private var navigationKeys = [UIView]()
    private var symbolKeys = [UIView]()

    init(session: Session) {
        self.session = session
        super.init(frame: CGRect(x: 0, y: 0, width: 390, height: KeyRow.rowHeight), inputViewStyle: .keyboard)
        allowsSelfSizing = true
        autoresizingMask = [.flexibleWidth]
        func key(_ title: String, icon: String = "", repeatable: Bool = false,
                 action: @escaping () -> Void) -> UIButton {
            let button = title == "Ctrl" ? ctrlButton : UIButton(type: .system)
            var cfg = UIButton.Configuration.gray()
            cfg.cornerStyle = .medium
            cfg.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 11, bottom: 6, trailing: 11)
            if icon.isEmpty {
                cfg.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 16, weight: .medium)]))
            } else {
                cfg.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold))
            }
            button.configuration = cfg
            button.accessibilityLabel = title == "Ctrl" ? "Control" : title
            button.addAction(UIAction { _ in UIDevice.current.playInputClick(); action() }, for: .primaryActionTriggered)
            if repeatable {
                let hold = ArrowHold(action: action)
                button.addGestureRecognizer(hold)
            }
            primaryRow.keys.addArrangedSubview(button)
            return button
        }

        _ = key("Esc") { [weak session] in session?.sendKeys(EscapeSequences.cmdEsc) }
        _ = key("Ctrl") { [weak self] in self?.toggleCtrl() }
        _ = key("Tab", icon: "arrow.right.to.line") { [weak session] in session?.sendKeys(EscapeSequences.cmdTab) }
        for direction in CursorKey.allCases {
            let button = key(direction.title, icon: direction.icon, repeatable: direction.isArrow) { [weak session] in
                session?.sendCursorKey(direction)
            }
            if !direction.isArrow { navigationKeys.append(button) }
        }
        let firstShortcut = primaryRow.keys.arrangedSubviews.count
        for symbol in ["|", "~", "/", "-", "_"] {
            symbolKeys.append(key(symbol) { [weak session] in session?.sendKeys(Array(symbol.utf8)) })
        }
        _ = key("^C") { [weak session] in session?.sendKeys([0x03]) }
        _ = key("^D") { [weak session] in session?.sendKeys([0x04]) }

        let fn = UIButton(type: .system)                          // F1-F12, in a menu: the row stays as it is
        var fc = UIButton.Configuration.gray()
        fc.cornerStyle = .medium
        fc.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 11, bottom: 6, trailing: 11)
        fc.attributedTitle = AttributedString("Fn", attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 16, weight: .medium)]))
        fn.configuration = fc
        fn.accessibilityLabel = String(localized: "Function keys")
        fn.showsMenuAsPrimaryAction = true
        fn.menu = UIMenu(title: "", options: .displayInline, children: KeyBar.functionKeys.enumerated().map { i, seq in
            UIAction(title: "F\(i + 1)") { [weak self] _ in self?.session?.sendKeys(Array(seq.utf8)) }
        } + [UIAction(title: String(localized: "Home")) { [weak self] _ in self?.session?.sendCursorKey(.home) },
             UIAction(title: String(localized: "End")) { [weak self] _ in self?.session?.sendCursorKey(.end) },
             UIAction(title: String(localized: "Page Up")) { [weak self] _ in self?.session?.sendKeys(Array("\u{1b}[5~".utf8)) },
             UIAction(title: String(localized: "Page Down")) { [weak self] _ in self?.session?.sendKeys(Array("\u{1b}[6~".utf8)) }])
        fn.preferredMenuElementOrder = .fixed
        primaryRow.keys.addArrangedSubview(fn)
        secondRowKeys = Array(primaryRow.keys.arrangedSubviews.dropFirst(firstShortcut))

        var hc = UIButton.Configuration.filled()
        hc.cornerStyle = .medium
        hc.image = UIImage(systemName: "keyboard.chevron.compact.down", withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold))
        hc.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        hide.configuration = hc
        hide.accessibilityLabel = String(localized: "Hide keyboard")
        hide.addAction(UIAction { [weak self] _ in _ = self?.session?.view.resignFirstResponder() }, for: .touchUpInside)
        hide.translatesAutoresizingMaskIntoConstraints = false

        var pc = UIButton.Configuration.gray()
        pc.cornerStyle = .medium
        pc.image = UIImage(systemName: "doc.on.clipboard")
        paste.configuration = pc
        paste.accessibilityLabel = String(localized: "Paste")
        paste.accessibilityHint = String(localized: "Touch and hold for selection and copy options.")
        paste.addAction(UIAction { [weak session] _ in session?.view.paste(nil) }, for: .primaryActionTriggered)
        paste.menu = UIMenu(children: [UIDeferredMenuElement.uncached { [weak session] completion in
            guard let view = session?.view else { completion([]); return }
            completion([
                UIAction(title: String(localized: "Select All Output")) { [weak view] _ in view?.selectAll(nil) },
                UIAction(title: String(localized: "Copy Selection"), attributes: view.getSelection()?.isEmpty == false ? [] : .disabled) { [weak view] _ in view?.copy(nil) }
            ])
        }])
        paste.translatesAutoresizingMaskIntoConstraints = false
        addSubview(paste)
        addSubview(primaryRow)
        addSubview(secondaryRow)
        secondaryRow.isHidden = true
        addSubview(hide)
        NSLayoutConstraint.activate([
            hide.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            hide.centerYAnchor.constraint(equalTo: secondaryRow.centerYAnchor),
            paste.centerYAnchor.constraint(equalTo: primaryRow.centerYAnchor),
            pasteBeforeHide,
            primaryRow.leadingAnchor.constraint(equalTo: leadingAnchor),
            primaryRow.trailingAnchor.constraint(equalTo: paste.leadingAnchor, constant: -6),
            primaryRow.topAnchor.constraint(equalTo: topAnchor),
            secondaryRow.leadingAnchor.constraint(equalTo: leadingAnchor),
            secondaryRow.trailingAnchor.constraint(equalTo: hide.leadingAnchor, constant: -6),
            secondaryTop,
        ])
        refreshLayout()
        NotificationCenter.default.addObserver(self, selector: #selector(refreshLayout), name: .lxKeyBarLayoutChanged, object: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: toolbarHeight)
    }

    override func systemLayoutSizeFitting(_ targetSize: CGSize) -> CGSize {
        var size = super.systemLayoutSizeFitting(targetSize)
        size.height = toolbarHeight
        return size
    }

    /// What xterm sends for F1-F12.
    static let functionKeys = ["\u{1b}OP", "\u{1b}OQ", "\u{1b}OR", "\u{1b}OS", "\u{1b}[15~", "\u{1b}[17~",
                               "\u{1b}[18~", "\u{1b}[19~", "\u{1b}[20~", "\u{1b}[21~", "\u{1b}[23~", "\u{1b}[24~"]

    @objc private func refreshLayout() {
        let defaults = UserDefaults.standard
        navigationKeys.forEach { $0.isHidden = !defaults.bool(forKey: "keyBarHomeEnd") }
        symbolKeys.forEach { $0.isHidden = defaults.object(forKey: "keyBarSymbols") as? Bool == false }

        let stacked = defaults.bool(forKey: "keyBarStacked")
        let wasStacked = !secondaryRow.isHidden
        guard stacked != wasStacked else { return }
        let destination = stacked ? secondaryRow.keys : primaryRow.keys
        for key in secondRowKeys {
            key.removeFromSuperview()
            destination.addArrangedSubview(key)
        }
        secondaryRow.isHidden = !stacked
        (stacked ? pasteBeforeHide : pasteAtEdge).isActive = false
        (stacked ? pasteAtEdge : pasteBeforeHide).isActive = true
        secondaryTop.constant = stacked ? KeyRow.rowHeight : 0
        toolbarHeight = KeyRow.rowHeight + secondaryTop.constant
        frame.size.height = toolbarHeight
        primaryRow.contentOffset = .zero
        secondaryRow.contentOffset = .zero
        invalidateIntrinsicContentSize()
        if window != nil, let terminal = session?.view, terminal.isFirstResponder {
            terminal.reloadInputViews()
        }
    }

    private func toggleCtrl() {
        guard let s = session else { return }
        s.ctrlArmed.toggle()
        updateCtrl()
    }

    func updateCtrl() {
        guard var cfg = ctrlButton.configuration else { return }
        cfg.baseBackgroundColor = session?.ctrlArmed == true ? .tintColor : nil
        cfg.baseForegroundColor = session?.ctrlArmed == true ? .white : nil
        ctrlButton.configuration = cfg
    }
}

/// Each row scrolls independently when its keys do not fit the keyboard width.
private final class KeyRow: UIScrollView {
    static let rowHeight: CGFloat = 46
    let keys = UIStackView()

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        showsHorizontalScrollIndicator = false
        keys.spacing = 6
        keys.translatesAutoresizingMaskIntoConstraints = false
        addSubview(keys)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: KeyRow.rowHeight),
            keys.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor, constant: 6),
            keys.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor, constant: -6),
            keys.centerYAnchor.constraint(equalTo: frameLayoutGuide.centerYAnchor),
            keys.heightAnchor.constraint(equalToConstant: 34),
            contentLayoutGuide.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }
}

enum CursorKey: CaseIterable {
    case home, end, up, down, left, right

    var title: String {
        switch self {
        case .up: return String(localized: "Up arrow")
        case .down: return String(localized: "Down arrow")
        case .left: return String(localized: "Left arrow")
        case .right: return String(localized: "Right arrow")
        case .home: return String(localized: "Home")
        case .end: return String(localized: "End")
        }
    }

    var icon: String {
        switch self {
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        case .left: return "arrow.left"
        case .right: return "arrow.right"
        case .home, .end: return ""
        }
    }

    var isArrow: Bool { self != .home && self != .end }

    func bytes(application: Bool) -> [UInt8] {
        switch self {
        case .up: return application ? EscapeSequences.moveUpApp : EscapeSequences.moveUpNormal
        case .down: return application ? EscapeSequences.moveDownApp : EscapeSequences.moveDownNormal
        case .left: return application ? EscapeSequences.moveLeftApp : EscapeSequences.moveLeftNormal
        case .right: return application ? EscapeSequences.moveRightApp : EscapeSequences.moveRightNormal
        case .home: return application ? EscapeSequences.moveHomeApp : EscapeSequences.moveHomeNormal
        case .end: return application ? EscapeSequences.moveEndApp : EscapeSequences.moveEndNormal
        }
    }
}

/// A recognized hold cancels the button's tap. Scrolling before the hold delay sends no keys.
private final class ArrowHold: UILongPressGestureRecognizer {
    private let repeatAction: () -> Void
    private var timer: Timer?

    init(action: @escaping () -> Void) {
        repeatAction = action
        super.init(target: nil, action: nil)
        minimumPressDuration = 0.4
        addTarget(self, action: #selector(track))
    }

    @objc private func track() {
        switch state {
        case .began:
            repeatAction()
            let timer = Timer(timeInterval: 0.08, repeats: true) { [weak self] timer in
                guard let self, let view = self.view, let window = view.window,
                      window.windowScene?.activationState == .foregroundActive,
                      view.bounds.contains(self.location(in: view)) else { timer.invalidate(); return }
                self.repeatAction()
            }
            self.timer = timer
            RunLoop.main.add(timer, forMode: .common)
        case .ended, .cancelled, .failed: stop()
        default: break
        }
    }

    private func stop() { timer?.invalidate(); timer = nil }

    override func reset() {
        stop()
        super.reset()
    }
}

extension Notification.Name {
    static let lxKeyBarLayoutChanged = Notification.Name("lxKeyBarLayoutChanged")
}
