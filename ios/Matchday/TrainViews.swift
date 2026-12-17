import UIKit

// The pieces of the app's Train screen (Train.swift), each drawn from TrainState and
// matching the page's own: the session bar, the session's header, a card per slot, notes,
// football, and the debrief. They only draw and report taps; the page does the rest.

// MARK: - Session bar

/// The sessions across the top, as the page's tabs: name, day, and a dot on the one he's owed.
final class SessionBar: UIView {
    var picked: (String) -> Void = { _ in }
    private let row = Style.stack(.horizontal, 0)
    private var ids: [String] = []
    private var buttons: [SessionButton] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Style.surface
        row.distribution = .fillEqually
        let line = UIView()
        line.backgroundColor = Style.rule
        addSubview(row)
        addSubview(line)
        row.translatesAutoresizingMaskIntoConstraints = false
        line.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor),
            row.heightAnchor.constraint(equalToConstant: 54),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.bottomAnchor.constraint(equalTo: bottomAnchor),
            line.heightAnchor.constraint(equalToConstant: 0.5),
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ tabs: [TrainTab], current: String) {
        let next = tabs.map { $0.id ?? "" }
        if next != ids {
            ids = next
            buttons.forEach { $0.removeFromSuperview() }
            buttons = next.map { id in
                let b = SessionButton()
                b.addAction(UIAction { [weak self] _ in self?.picked(id) }, for: .touchUpInside)
                row.addArrangedSubview(b)
                return b
            }
        }
        for (b, tab) in zip(buttons, tabs) {
            b.set(name: tab.name ?? "", day: tab.day ?? "", next: tab.next ?? false, on: tab.id == current)
        }
    }
}

final class SessionButton: UIControl {
    private let name = Style.label(Style.display(17), Style.ink3, lines: 1)
    private let day = Style.label(Style.mono(10), Style.ink3, lines: 1)
    private let dot = UIView()
    private let underline = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        name.textAlignment = .center
        name.adjustsFontSizeToFitWidth = true
        name.minimumScaleFactor = 0.7
        dot.backgroundColor = Style.accent
        dot.layer.cornerRadius = 3
        underline.backgroundColor = Style.accent
        underline.layer.cornerRadius = 1.5
        let dayRow = Style.stack(.horizontal, 4, [day, dot])
        dayRow.alignment = .center
        let col = Style.stack(.vertical, 1, [name, dayRow])
        col.alignment = .center
        col.isUserInteractionEnabled = false
        addSubview(col)
        addSubview(underline)
        col.translatesAutoresizingMaskIntoConstraints = false
        underline.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            col.centerXAnchor.constraint(equalTo: centerXAnchor),
            col.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -1),
            col.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
            col.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2),
            dot.widthAnchor.constraint(equalToConstant: 6),
            dot.heightAnchor.constraint(equalToConstant: 6),
            underline.bottomAnchor.constraint(equalTo: bottomAnchor),
            underline.heightAnchor.constraint(equalToConstant: 3),
            underline.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            underline.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func set(name: String, day: String, next: Bool, on: Bool) {
        self.name.attributedText = NSAttributedString(string: name.uppercased(), attributes: [
            .font: Style.display(17), .foregroundColor: on ? Style.ink : Style.ink3, .kern: 0.6])
        self.day.attributedText = Style.caps(day, Style.mono(10), on ? Style.ink2 : Style.ink3)
        dot.isHidden = !next
        underline.isHidden = !on
        accessibilityLabel = name + (next ? ", next up" : "")
        accessibilityTraits = on ? [.button, .selected] : .button
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.5 : 1 }
    }
}

// MARK: - Header

/// The top of a lift: day, name, the brief, the coach's note, last night's sleep, the
/// counts and the short-version switch.
final class SessionHeader: UIView {
    var toggleShort: () -> Void = {}
    let ready = ReadyCard()
    private let meta = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let title = Style.label(Style.display(44), Style.ink)
    private let brief = Style.label(Style.body(16), Style.ink2)
    private let coach = SideNote(label: "Coach", color: Style.accent)
    private let stats = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let logged = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let short = UIButton(type: .custom)

    override init(frame: CGRect) {
        super.init(frame: frame)
        logged.textAlignment = .right
        logged.setContentHuggingPriority(.required, for: .horizontal)
        logged.setContentCompressionResistancePriority(.required, for: .horizontal)
        let counts = Style.stack(.horizontal, 8, [stats, logged])
        short.layer.cornerRadius = 10
        short.layer.cornerCurve = .continuous
        short.layer.borderWidth = 1
        short.heightAnchor.constraint(equalToConstant: 44).isActive = true
        short.addAction(UIAction { [weak self] _ in self?.toggleShort() }, for: .touchUpInside)
        let col = Style.stack(.vertical, 10, [meta, title, brief, coach, ready, counts, short])
        col.setCustomSpacing(0, after: meta)
        col.setCustomSpacing(4, after: title)
        col.setCustomSpacing(16, after: brief)
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 4, left: 0, bottom: 8, right: 0))
        registerForTraitChanges([UITraitUserInterfaceStyle.self], action: #selector(recolour))
    }

    required init?(coder: NSCoder) { return nil }

    private var shortOn = false

    func update(_ s: TrainSession) {
        let m = NSMutableAttributedString(attributedString: Style.caps(s.meta ?? "", Style.mono(11), Style.ink3))
        if s.next == true {
            m.append(NSAttributedString(string: "   "))
            m.append(Style.caps("Next up", Style.mono(10, .semibold), Style.accent))
        }
        meta.attributedText = m
        title.attributedText = NSAttributedString(string: (s.name ?? "").uppercased(), attributes: [
            .font: Style.display(44), .foregroundColor: Style.ink, .kern: 0.4])
        brief.attributedText = Style.text(s.brief ?? "", Style.body(16), Style.ink2)
        brief.isHidden = (s.brief ?? "").isEmpty
        coach.set(s.note ?? "")
        coach.isHidden = (s.note ?? "").isEmpty
        ready.update(s.ready)
        ready.isHidden = s.ready == nil

        let counts = NSMutableAttributedString()
        for (n, word) in [(s.slots, "slots"), (s.sets, "sets"), (s.mins, "min")] {
            guard let n, !n.isEmpty else { continue }
            if counts.length > 0 { counts.append(NSAttributedString(string: "   ")) }
            counts.append(NSAttributedString(string: n, attributes: [.font: Style.mono(15, .semibold), .foregroundColor: Style.ink]))
            counts.append(Style.caps(" " + word, Style.mono(11), Style.ink3))
        }
        stats.attributedText = counts
        let done = NSMutableAttributedString(string: s.logged ?? "0", attributes: [
            .font: Style.mono(15, .semibold), .foregroundColor: Style.accent])
        done.append(NSAttributedString(string: "/" + (s.of ?? ""), attributes: [.font: Style.mono(13), .foregroundColor: Style.ink3]))
        done.append(Style.caps(" logged", Style.mono(11), Style.ink3))
        logged.attributedText = done

        short.isHidden = s.short == nil
        shortOn = s.short?.on ?? false
        short.setAttributedTitle(Style.caps(s.short?.label ?? "", Style.mono(12, .medium), shortOn ? Style.accent : Style.ink2), for: .normal)
        recolour()
    }

    @objc private func recolour() {
        short.backgroundColor = shortOn ? Style.accentSoft : .clear
        short.layer.borderColor = (shortOn ? Style.accent : Style.rule2).resolvedColor(with: traitCollection).cgColor
    }
}

/// A note with a coloured rule down its left and a small label: the coach's note, a call.
final class SideNote: UIView {
    private let text = Style.label(Style.body(15), Style.ink)
    private let caption: String
    private let color: UIColor

    init(label: String, color: UIColor) {
        caption = label
        self.color = color
        super.init(frame: .zero)
        let rule = UIView()
        rule.backgroundColor = color
        rule.layer.cornerRadius = 1
        addSubview(rule)
        addSubview(text)
        rule.translatesAutoresizingMaskIntoConstraints = false
        text.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            rule.leadingAnchor.constraint(equalTo: leadingAnchor),
            rule.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            rule.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            rule.widthAnchor.constraint(equalToConstant: 2),
            text.leadingAnchor.constraint(equalTo: rule.trailingAnchor, constant: 10),
            text.trailingAnchor.constraint(equalTo: trailingAnchor),
            text.topAnchor.constraint(equalTo: topAnchor),
            text.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func set(_ body: String, size: CGFloat = 15) {
        let t = NSMutableAttributedString(attributedString: Style.caps(caption, Style.mono(10, .semibold), color, kern: 1.3))
        t.append(NSAttributedString(string: "\n"))
        t.append(Style.text(body, Style.body(size), Style.ink, lineHeight: 1.35))
        text.attributedText = t
    }
}

/// Last night's sleep, as the page's readiness card. It shows only; Update sends the watch data.
final class ReadyCard: CardView {
    var onUpdate: () -> Void = {}
    private let title = Style.label(Style.display(18, semibold: true), Style.ink, lines: 1)
    private let time = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let rows = Style.stack(.vertical, 8)
    private var shown: TrainReady?

    override init(frame: CGRect) {
        super.init(frame: frame)
        let update = UIButton(type: .system)
        update.setAttributedTitle(Style.caps("Update", Style.mono(11, .semibold), Style.accent), for: .normal)
        update.addAction(UIAction { [weak self] _ in self?.onUpdate() }, for: .touchUpInside)
        update.setContentHuggingPriority(.required, for: .horizontal)
        time.setContentHuggingPriority(.required, for: .horizontal)
        let head = Style.stack(.horizontal, 8, [title, time, update])
        head.alignment = .firstBaseline
        let col = Style.stack(.vertical, 10, [head, rows])
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 12, left: 14, bottom: 14, right: 14))
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ r: TrainReady?) {
        guard let r, r != shown else { return }
        shown = r
        title.text = r.title
        time.text = r.time
        rows.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if let stale = r.stale, !stale.isEmpty {
            rows.addArrangedSubview(Style.label(Style.body(13), Style.ink2).with(stale))
        }
        for row in r.rows ?? [] {
            let k = Style.label(Style.mono(10, .medium), Style.ink3, lines: 1)
            k.attributedText = Style.caps(row.k ?? "", Style.mono(10, .medium), Style.ink3)
            k.widthAnchor.constraint(equalToConstant: 92).isActive = true
            let v = Style.label(Style.mono(15, .semibold), row.off == true ? Style.amber : Style.ink, lines: 1)
            v.text = row.v
            v.setContentHuggingPriority(.required, for: .horizontal)
            v.setContentCompressionResistancePriority(.required, for: .horizontal)
            let note = Style.label(Style.body(13), Style.ink2).with(row.note ?? "")
            let line = Style.stack(.horizontal, 10, [k, v, note])
            line.alignment = .firstBaseline
            rows.addArrangedSubview(line)
        }
        if let foot = r.foot, !foot.isEmpty {
            rows.addArrangedSubview(Style.label(Style.body(12), Style.ink3).with(foot))
        }
    }
}

extension UILabel {
    func with(_ text: String) -> UILabel {
        self.text = text
        return self
    }
}

// MARK: - Slot card

/// One slot: what to do, what happened last time, the review, and the boxes to log it in.
final class SlotCard: CardView {
    var onWeight: (String) -> Void = { _ in }
    var onRep: (Int, String) -> Void = { _, _ in }
    var onSwap: (String) -> Void = { _ in }
    /// "Any exercise…": the app's picker (build 13).
    var onAny: () -> Void = {}
    var onFocus: (UIView) -> Void = { _ in }
    /// An own-workout card's buttons: a set fewer, a set more, take it out.
    var onLess: () -> Void = {}
    var onMore: () -> Void = {}
    var onRemove: () -> Void = {}
    /// The boxes in order, for the keyboard's Next.
    private(set) var fields: [UITextField] = []
    private(set) var done = false

    private let number = Style.label(Style.display(30), Style.ink, lines: 1)
    private let check = UIImageView(image: UIImage(systemName: "checkmark"))
    private let kick = UIButton(type: .custom)
    private let target = Style.label(Style.mono(13), Style.ink2, lines: 1)
    private let name = Style.label(Style.display(26), Style.ink)
    private let swapped = Style.label(Style.body(13), Style.amber)
    private let today = Style.label(Style.body(16), Style.ink)
    private let last = Style.label(Style.mono(12), Style.ink2)
    private let whyButton = UIButton(type: .custom)
    private let why = Style.label(Style.body(14), Style.ink2)
    private let chip = Chip()
    private let reviewLine = Style.label(Style.body(13), Style.ink2)
    private let call = SideNote(label: "Call", color: Style.amber)
    private var weight: EntryBox?
    private var sets: [EntryBox] = []
    private var whyOpen = false
    private var lastRow = UIView()
    private var reviewRow = UIView()

    init(bw: Bool, sets count: Int, keys: UIView?, controls: Bool = false) {
        super.init(frame: .zero)
        check.tintColor = Style.accent
        check.contentMode = .scaleAspectFit
        check.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        number.textAlignment = .center
        let side = Style.stack(.vertical, 2, [number, check])
        side.alignment = .center
        let divider = UIView()
        divider.backgroundColor = Style.rule

        kick.contentHorizontalAlignment = .leading
        kick.showsMenuAsPrimaryAction = true
        target.textAlignment = .right
        target.setContentCompressionResistancePriority(.required, for: .horizontal)
        let top = Style.stack(.horizontal, 8, [kick, target])
        top.alignment = .center
        // An own workout's exercise has a ··· menu, as Strong's: a set more or fewer, or out.
        if controls {
            let more = UIButton(type: .system)
            more.setImage(UIImage(systemName: "ellipsis.circle"), for: .normal)
            more.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 20), forImageIn: .normal)
            more.tintColor = Style.ink2
            more.accessibilityLabel = "Exercise options"
            more.setContentHuggingPriority(.required, for: .horizontal)
            more.widthAnchor.constraint(equalToConstant: 36).isActive = true
            more.showsMenuAsPrimaryAction = true
            more.menu = UIMenu(children: [
                UIAction(title: "Add a set", image: UIImage(systemName: "plus"),
                         attributes: count < 10 ? [] : [.disabled]) { [weak self] _ in self?.onMore() },
                UIAction(title: "Remove the last set", image: UIImage(systemName: "minus"),
                         attributes: count > 1 ? [] : [.disabled]) { [weak self] _ in self?.onLess() },
                UIMenu(title: "", options: .displayInline, children: [
                    UIAction(title: "Remove exercise", image: UIImage(systemName: "xmark"),
                             attributes: .destructive) { [weak self] _ in self?.onRemove() },
                ]),
            ])
            top.addArrangedSubview(more)
        }

        whyButton.setAttributedTitle(Style.caps("Why", Style.mono(10, .semibold), Style.ink3), for: .normal)
        whyButton.setContentHuggingPriority(.required, for: .horizontal)
        whyButton.addAction(UIAction { [weak self] _ in self?.toggleWhy() }, for: .touchUpInside)
        let lastLabel = Style.label(Style.mono(10, .medium), Style.ink3, lines: 1)
        lastLabel.attributedText = Style.caps("Last", Style.mono(10, .medium), Style.ink3)
        lastLabel.setContentHuggingPriority(.required, for: .horizontal)
        let lastLine = Style.stack(.horizontal, 10, [lastLabel, last, whyButton])
        lastLine.alignment = .firstBaseline
        lastRow = lastLine
        why.isHidden = true

        chip.setContentHuggingPriority(.required, for: .horizontal)
        let review = Style.stack(.horizontal, 8, [chip, reviewLine])
        review.alignment = .firstBaseline
        reviewRow = review

        // The boxes: kilograms (or BW), then one per set.
        let log = Style.stack(.horizontal, 6)
        log.alignment = .fill
        if bw {
            let box = EntryBox(caption: nil, unit: nil, fixed: "BW")
            box.widthAnchor.constraint(equalToConstant: 58).isActive = true
            log.addArrangedSubview(box)
        } else {
            let box = EntryBox(caption: nil, unit: "kg", fixed: nil)
            box.field.keyboardType = .decimalPad
            box.field.inputAccessoryView = keys
            box.widthAnchor.constraint(equalToConstant: 84).isActive = true
            box.field.addAction(UIAction { [weak self, weak box] _ in
                self?.onWeight(box?.field.text ?? "")
            }, for: .editingChanged)
            box.field.addAction(UIAction { [weak self, weak box] _ in
                if let box { self?.onFocus(box) }
            }, for: .editingDidBegin)
            weight = box
            fields.append(box.field)
            log.addArrangedSubview(box)
        }
        // Five sets to a row: more (an own workout's can have ten) wrap under the first five.
        let setRows = Style.stack(.vertical, 6)
        var setRow = Style.stack(.horizontal, 6)
        for k in 0..<count {
            if k % 5 == 0 {
                setRow = Style.stack(.horizontal, 6)
                setRow.distribution = .fillEqually
                setRows.addArrangedSubview(setRow)
            }
            let box = EntryBox(caption: "\(k + 1)", unit: nil, fixed: nil, tints: true)
            box.field.keyboardType = .numberPad
            box.field.inputAccessoryView = keys
            box.field.accessibilityLabel = "Set \(k + 1) reps"
            box.field.addAction(UIAction { [weak self, weak box] _ in
                self?.onRep(k, box?.field.text ?? "")
            }, for: .editingChanged)
            box.field.addAction(UIAction { [weak self, weak box] _ in
                if let box { self?.onFocus(box) }
            }, for: .editingDidBegin)
            sets.append(box)
            fields.append(box.field)
            box.heightAnchor.constraint(equalToConstant: 54).isActive = true
            setRow.addArrangedSubview(box)
        }
        // The last row keeps the others' box width.
        if count > 5 { for _ in 0..<((5 - count % 5) % 5) { setRow.addArrangedSubview(UIView()) } }
        log.addArrangedSubview(setRows)
        log.alignment = .top
        if let first = log.arrangedSubviews.first, first !== setRows {
            first.heightAnchor.constraint(equalToConstant: 54).isActive = true
        }
        if count == 0 { log.heightAnchor.constraint(equalToConstant: 54).isActive = true }

        let main = Style.stack(.vertical, 8, [top, name, swapped, today, lastLine, why, review, call, log])
        main.setCustomSpacing(2, after: top)
        main.setCustomSpacing(12, after: call)
        main.setCustomSpacing(12, after: review)
        if controls {
            // Strong's "+ Add Set", under the boxes.
            let add = UIButton(type: .custom)
            add.backgroundColor = Style.surface2
            add.layer.cornerRadius = 8
            add.layer.cornerCurve = .continuous
            add.setAttributedTitle(Style.caps("+ Add set", Style.mono(11, .medium), Style.ink2), for: .normal)
            add.setAttributedTitle(Style.caps("Ten sets", Style.mono(11, .medium), Style.ink3), for: .disabled)
            add.isEnabled = count < 10
            add.heightAnchor.constraint(equalToConstant: 34).isActive = true
            add.addAction(UIAction { [weak self] _ in self?.onMore() }, for: .touchUpInside)
            main.addArrangedSubview(add)
            main.setCustomSpacing(8, after: log)
        }

        addSubview(side)
        addSubview(divider)
        addSubview(main)
        for v in [side, divider, main] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            side.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            side.leadingAnchor.constraint(equalTo: leadingAnchor),
            side.widthAnchor.constraint(equalToConstant: 44),
            divider.leadingAnchor.constraint(equalTo: side.trailingAnchor),
            divider.topAnchor.constraint(equalTo: topAnchor),
            divider.bottomAnchor.constraint(equalTo: bottomAnchor),
            divider.widthAnchor.constraint(equalToConstant: 0.5),
            main.leadingAnchor.constraint(equalTo: divider.trailingAnchor, constant: 14),
            main.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            main.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            main.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ x: TrainSlot) {
        isHidden = x.hidden ?? false
        number.text = "\((x.i ?? 0) + 1)"
        done = x.done ?? false
        check.isHidden = !done
        border = done ? Style.accent : Style.rule

        // Every slot swaps: its own choices, then any exercise at all (the picker). An own
        // workout's card has no options, so no menu.
        let options = x.options ?? []
        let swappable = !options.isEmpty
        let kickText = NSMutableAttributedString(attributedString: Style.caps(
            x.kick ?? "", Style.mono(11, .semibold), x.anchor == true ? Style.accent : Style.ink3, kern: 1.3))
        if swappable {
            kickText.append(NSAttributedString(string: "  ⇄", attributes: [.font: Style.mono(12, .semibold), .foregroundColor: Style.accent]))
            let choices: [UIMenuElement] = options.map { o in
                let name = o.name ?? ""
                let tags: [String?] = [o.prescribed == true ? "Prescribed" : nil, o.seen]
                let sub = tags.compactMap { $0 }.filter { !$0.isEmpty }
                return UIAction(title: name, subtitle: sub.isEmpty ? nil : sub.joined(separator: " · "),
                                state: o.active == true ? .on : .off) { [weak self] _ in self?.onSwap(name) }
            }
            let anything = UIAction(title: "Any exercise…", subtitle: "Search everything you've logged, or add one",
                               image: UIImage(systemName: "magnifyingglass")) { [weak self] _ in self?.onAny() }
            kick.menu = UIMenu(title: "Swap for today", children: [
                UIMenu(title: "", options: .displayInline, children: choices),
                UIMenu(title: "", options: .displayInline, children: [anything]),
            ])
        } else {
            kick.menu = nil
        }
        kick.isUserInteractionEnabled = swappable
        kick.setAttributedTitle(kickText, for: .normal)

        let t = NSMutableAttributedString(string: x.target ?? "", attributes: [.font: Style.mono(13, .semibold), .foregroundColor: Style.ink])
        if let scheme = x.scheme, !scheme.isEmpty {
            t.append(NSAttributedString(string: " · " + scheme, attributes: [.font: Style.mono(13), .foregroundColor: Style.ink2]))
        }
        if let total = x.total, !total.isEmpty {
            t.append(NSAttributedString(string: "  " + total, attributes: [.font: Style.mono(13, .semibold), .foregroundColor: Style.accent]))
        }
        target.attributedText = t

        name.attributedText = NSAttributedString(string: x.name ?? "", attributes: [.font: Style.display(26), .foregroundColor: Style.ink])
        swapped.text = x.swapped
        swapped.isHidden = (x.swapped ?? "").isEmpty
        today.attributedText = Style.text(x.today ?? "", Style.body(16), Style.ink, lineHeight: 1.35)
        today.isHidden = (x.today ?? "").isEmpty
        last.attributedText = Style.text(x.last ?? "", Style.mono(12), Style.ink2, lineHeight: 1.3)
        lastRow.isHidden = (x.last ?? "").isEmpty && (x.why ?? "").isEmpty
        whyButton.isHidden = (x.why ?? "").isEmpty
        why.attributedText = Style.text(x.why ?? "", Style.body(14), Style.ink2, lineHeight: 1.35)
        why.isHidden = !whyOpen || (x.why ?? "").isEmpty
        if let r = x.review {
            chip.set(r.word ?? "", status: r.status ?? "", top: r.top ?? false)
            reviewLine.attributedText = Style.text(r.line ?? "", Style.body(13), Style.ink2, lineHeight: 1.3)
            reviewRow.isHidden = false
        } else {
            reviewRow.isHidden = true
        }
        call.set(x.call ?? "", size: 14)
        call.isHidden = (x.call ?? "").isEmpty

        weight?.set(x.weight ?? "", hint: "–")
        for (k, box) in sets.enumerated() {
            let reps = x.reps ?? []
            box.set(k < reps.count ? reps[k] : "", hint: x.hint ?? "")
        }
    }

    private func toggleWhy() {
        whyOpen.toggle()
        why.isHidden = !whyOpen
        whyButton.setAttributedTitle(Style.caps(whyOpen ? "Hide" : "Why", Style.mono(10, .semibold), Style.ink3), for: .normal)
    }
}

/// The review's word on a slot: Moving, Holding, Flat, New (and Top of band).
final class Chip: UILabel {
    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 4
        layer.masksToBounds = true
        textAlignment = .center
    }

    required init?(coder: NSCoder) { return nil }

    func set(_ word: String, status: String, top: Bool) {
        let good = status == "moving" || top, flat = status == "flat"
        let fg = good ? Style.accent : flat ? Style.amber : Style.ink3
        backgroundColor = good ? Style.accentSoft : flat ? Style.amberSoft : Style.surface2
        attributedText = Style.caps(top && !good ? word + " · top" : word, Style.mono(10, .semibold), fg)
    }

    override var intrinsicContentSize: CGSize {
        let s = super.intrinsicContentSize
        return CGSize(width: s.width + 12, height: s.height + 4)
    }
}

/// A box to type a number in: the weight, or one set's reps, with its set number in the
/// corner. `fixed` shows a word instead of a field (BW). `tints`: green once it holds a
/// number, as Strong greens a set it's ticked (the reps boxes; the weight is filled in
/// before he lifts).
final class EntryBox: CardView {
    let field = UITextField()
    private let tints: Bool

    init(caption: String?, unit: String?, fixed: String?, tints: Bool = false) {
        self.tints = tints
        super.init(frame: .zero)
        backgroundColor = Style.ground
        border = Style.rule2
        layer.cornerRadius = 10
        if let fixed {
            let l = Style.label(Style.mono(15, .semibold), Style.ink2, lines: 1)
            l.text = fixed
            l.textAlignment = .center
            addSubview(l)
            l.pin(to: self)
            return
        }
        field.font = Style.mono(18, .medium)
        field.textColor = Style.ink
        field.textAlignment = .center
        field.adjustsFontSizeToFitWidth = true
        field.minimumFontSize = 11
        field.tintColor = Style.accent
        addSubview(field)
        field.translatesAutoresizingMaskIntoConstraints = false
        var right: CGFloat = -4
        if let unit {
            let u = Style.label(Style.mono(11), Style.ink3, lines: 1)
            u.text = unit
            addSubview(u)
            u.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                u.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
                u.centerYAnchor.constraint(equalTo: centerYAnchor, constant: 1),
            ])
            right = -26
        }
        if let caption {
            let c = Style.label(Style.mono(9, .medium), Style.ink3, lines: 1)
            c.text = caption
            addSubview(c)
            c.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                c.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
                c.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            ])
        }
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            field.trailingAnchor.constraint(equalTo: trailingAnchor, constant: right),
            field.topAnchor.constraint(equalTo: topAnchor),
            field.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        // A tap anywhere in the box types in it.
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapToType)))
        if tints { field.addAction(UIAction { [weak self] _ in self?.tint() }, for: .editingChanged) }
    }

    required init?(coder: NSCoder) { return nil }

    @objc private func tapToType() { field.becomeFirstResponder() }

    /// What the page has; left alone while it is being typed in.
    func set(_ value: String, hint: String) {
        if !field.isFirstResponder, field.text != value { field.text = value }
        field.attributedPlaceholder = NSAttributedString(string: hint, attributes: [
            .font: Style.mono(hint.count > 3 ? 12 : 15), .foregroundColor: Style.ink3])
        tint()
    }

    private func tint() {
        guard tints else { return }
        let filled = !(field.text ?? "").isEmpty
        backgroundColor = filled ? Style.accentSoft : Style.ground
        border = filled ? Style.accent.withAlphaComponent(0.45) : Style.rule2
    }
}

// MARK: - Notes

/// Notes and the extra line, saved with the session.
final class NotesPanel: CardView {
    var onNotes: (String) -> Void = { _ in }
    var onExtra: (String) -> Void = { _ in }
    var onFocus: (UIView) -> Void = { _ in }
    private let notes = NoteView(placeholder: "Notes — feel, anything worth flagging…")
    private let extra = NoteView(placeholder: "Extra — finishers, core… e.g. push-ups 3×15, dead hang 30s×3")

    init(caption: String = "Saved with the session", withExtra: Bool = true) {
        super.init(frame: .zero)
        let head = Style.label(Style.mono(11), Style.ink3, lines: 1)
        let h = NSMutableAttributedString(attributedString: Style.caps("Notes", Style.mono(11, .semibold), Style.ink))
        h.append(NSAttributedString(string: "   "))
        h.append(Style.caps(caption, Style.mono(10), Style.ink3))
        head.attributedText = h
        notes.changed = { [weak self] text in self?.onNotes(text) }
        extra.changed = { [weak self] text in self?.onExtra(text) }
        notes.began = { [weak self, weak n = notes] in if let n { self?.onFocus(n) } }
        extra.began = { [weak self, weak e = extra] in if let e { self?.onFocus(e) } }
        extra.isHidden = !withExtra
        let col = Style.stack(.vertical, 8, [head, notes, extra])
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
    }

    required init?(coder: NSCoder) { return nil }

    func update(notes n: String, extra e: String) {
        notes.set(n)
        extra.set(e)
    }
}

final class NoteView: UITextView, UITextViewDelegate {
    var changed: (String) -> Void = { _ in }
    var began: () -> Void = {}
    private let hint = Style.label(Style.body(15), Style.ink3)

    init(placeholder: String) {
        super.init(frame: .zero, textContainer: nil)
        delegate = self
        font = Style.body(15)
        textColor = Style.ink
        tintColor = Style.accent
        backgroundColor = Style.ground
        isScrollEnabled = false
        layer.cornerRadius = 10
        layer.cornerCurve = .continuous
        textContainerInset = UIEdgeInsets(top: 11, left: 8, bottom: 11, right: 8)
        hint.text = placeholder
        addSubview(hint)
        hint.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hint.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 13),
            hint.topAnchor.constraint(equalTo: topAnchor, constant: 11),
            hint.widthAnchor.constraint(equalTo: widthAnchor, constant: -26),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 48),
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func set(_ value: String) {
        if !isFirstResponder, text != value { text = value }
        hint.isHidden = !text.isEmpty
    }

    func textViewDidBeginEditing(_ textView: UITextView) {
        began()
    }

    func textViewDidChange(_ textView: UITextView) {
        hint.isHidden = !text.isEmpty
        changed(text)
    }
}

// MARK: - Football

/// The match: played or not, effort 1–10, notes, and the watch.
final class FootballPanel: UIView {
    var onPlayed: (Bool) -> Void = { _ in }
    var onEffort: (Int) -> Void = { _ in }
    var onNotes: (String) -> Void = { _ in }
    var onWatch: () -> Void = {}
    let notes = NotesPanel(caption: "Saved with the match", withExtra: false)
    private let meta = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let title = Style.label(Style.display(44), Style.ink, lines: 1)
    private let text = Style.label(Style.body(16), Style.ink2)
    private let stats = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let played = UISegmentedControl(items: ["Played", "Didn’t play"])
    private let effortCard = CardView()
    private let effort = EffortGrid()
    private let read = Style.label(Style.mono(12, .medium), Style.ink2, lines: 1)
    private let watch = Style.label(Style.mono(12), Style.ink2)

    override init(frame: CGRect) {
        super.init(frame: frame)
        title.attributedText = NSAttributedString(string: "FOOTBALL", attributes: [.font: Style.display(44), .foregroundColor: Style.ink, .kern: 0.4])
        played.selectedSegmentTintColor = Style.accent
        played.setTitleTextAttributes([.font: Style.mono(13, .medium), .foregroundColor: Style.ink2], for: .normal)
        played.setTitleTextAttributes([.font: Style.mono(13, .semibold), .foregroundColor: Style.accentInk], for: .selected)
        played.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.onPlayed(self.played.selectedSegmentIndex == 0)
        }, for: .valueChanged)
        played.heightAnchor.constraint(equalToConstant: 40).isActive = true

        effort.onPick = { [weak self] v in self?.onEffort(v) }
        let grid = effort
        let effortHead = Style.label(Style.mono(11), Style.ink3, lines: 1)
        let eh = NSMutableAttributedString(attributedString: Style.caps("Effort", Style.mono(11, .semibold), Style.ink))
        eh.append(NSAttributedString(string: "   "))
        eh.append(Style.caps("The whole session, ~30 min after", Style.mono(10), Style.ink3))
        effortHead.attributedText = eh
        let effortCol = Style.stack(.vertical, 10, [effortHead, grid, read])
        effortCard.addSubview(effortCol)
        effortCol.pin(to: effortCard, inset: UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))

        notes.onNotes = { [weak self] text in self?.onNotes(text) }

        let watchCard = CardView()
        let send = UIButton(type: .system)
        send.setAttributedTitle(Style.caps("Send watch data", Style.mono(12, .semibold), Style.accent), for: .normal)
        send.addAction(UIAction { [weak self] _ in self?.onWatch() }, for: .touchUpInside)
        let watchHead = Style.label(Style.mono(11), Style.ink3, lines: 1)
        watchHead.attributedText = Style.caps("Watch", Style.mono(11, .semibold), Style.ink)
        let watchCol = Style.stack(.vertical, 8, [watchHead, watch, send])
        watchCol.alignment = .leading
        watchCard.addSubview(watchCol)
        watchCol.pin(to: watchCard, inset: UIEdgeInsets(top: 12, left: 12, bottom: 8, right: 12))

        let col = Style.stack(.vertical, 10, [meta, title, text, stats, played, effortCard, notes, watchCard])
        col.setCustomSpacing(0, after: meta)
        col.setCustomSpacing(16, after: stats)
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 4, left: 0, bottom: 0, right: 0))
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ f: TrainFootball) {
        let m = NSMutableAttributedString(attributedString: Style.caps(f.meta ?? "", Style.mono(11), Style.ink3))
        if f.logged == true {
            m.append(NSAttributedString(string: "   "))
            m.append(Style.caps("Logged", Style.mono(10, .semibold), Style.accent))
        }
        meta.attributedText = m
        text.attributedText = Style.text(f.text ?? "", Style.body(16), Style.ink2)
        let s = NSMutableAttributedString()
        let games: String? = f.games.map { "\($0)" }, minutes: String? = f.minutes.map { "\($0)" }
        for (n, word) in [(games, "games"), (minutes, "min")] {
            guard let n else { continue }
            s.append(NSAttributedString(string: n, attributes: [.font: Style.mono(15, .semibold), .foregroundColor: Style.ink]))
            s.append(Style.caps(" " + word + "   ", Style.mono(11), Style.ink3))
        }
        s.append(Style.caps("load ", Style.mono(11), Style.ink3))
        s.append(NSAttributedString(string: f.load ?? "—", attributes: [.font: Style.mono(15, .semibold), .foregroundColor: Style.accent]))
        stats.attributedText = s
        let isPlayed = f.played ?? true
        played.selectedSegmentIndex = isPlayed ? 0 : 1
        effortCard.isHidden = !isPlayed
        effort.set(f.effort)
        read.text = f.read
        notes.update(notes: f.notes ?? "", extra: "")
        watch.text = f.watch
    }
}

/// Effort 1–10 in two rows of five, the page's .effort-scale.
final class EffortGrid: UIView {
    var onPick: (Int) -> Void = { _ in }
    private var buttons: [UIButton] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        let grid = Style.stack(.vertical, 6)
        for r in 0..<2 {
            let row = Style.stack(.horizontal, 6)
            row.distribution = .fillEqually
            for c in 1...5 {
                let v = r * 5 + c
                let b = UIButton(type: .custom)
                b.layer.cornerRadius = 10
                b.layer.cornerCurve = .continuous
                b.heightAnchor.constraint(equalToConstant: 46).isActive = true
                b.addAction(UIAction { [weak self] _ in
                    UISelectionFeedbackGenerator().selectionChanged()
                    self?.onPick(v)
                }, for: .touchUpInside)
                b.accessibilityLabel = "Effort \(v)"
                buttons.append(b)
                row.addArrangedSubview(b)
            }
            grid.addArrangedSubview(row)
        }
        addSubview(grid)
        grid.pin(to: self)
        set(nil)
    }

    required init?(coder: NSCoder) { return nil }

    func set(_ effort: Int?) {
        for (k, b) in buttons.enumerated() {
            let on = effort == k + 1
            b.backgroundColor = on ? Style.accent : Style.ground
            b.setAttributedTitle(NSAttributedString(string: "\(k + 1)", attributes: [
                .font: Style.mono(16, .semibold), .foregroundColor: on ? Style.accentInk : Style.ink]), for: .normal)
        }
    }
}

// MARK: - Own workout

/// The top of the own workout: the day, its name (typed, or Class / Gym with others), what
/// it is, and the counts.
final class OwnHeader: UIView {
    var onName: (String) -> Void = { _ in }
    var onPreset: (String) -> Void = { _ in }
    var onFocus: (UIView) -> Void = { _ in }
    let name = UITextField()
    private let meta = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private let presets = Style.stack(.horizontal, 6)
    private let text = Style.label(Style.body(15), Style.ink2)
    private let counts = Style.label(Style.mono(11), Style.ink3, lines: 1)
    private var presetNames: [String] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        name.font = Style.display(40)
        name.textColor = Style.ink
        name.tintColor = Style.accent
        name.autocapitalizationType = .words
        name.autocorrectionType = .no
        name.returnKeyType = .done
        name.attributedPlaceholder = NSAttributedString(string: "NAME IT", attributes: [
            .font: Style.display(40), .foregroundColor: Style.ink3.withAlphaComponent(0.55)])
        name.addAction(UIAction { [weak self] _ in self?.onName(self?.name.text ?? "") }, for: .editingChanged)
        name.addAction(UIAction { [weak self] _ in if let self { self.onFocus(self.name) } }, for: .editingDidBegin)
        name.addAction(UIAction { [weak self] _ in self?.name.resignFirstResponder() }, for: .editingDidEndOnExit)
        name.heightAnchor.constraint(equalToConstant: 50).isActive = true
        presets.alignment = .leading
        let presetRow = Style.stack(.horizontal, 0, [presets, UIView()])
        let col = Style.stack(.vertical, 8, [meta, name, presetRow, text, counts])
        col.setCustomSpacing(2, after: meta)
        col.setCustomSpacing(12, after: presetRow)
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 4, left: 0, bottom: 8, right: 0))
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ o: TrainOwn) {
        let m = NSMutableAttributedString(attributedString: Style.caps(o.meta ?? "", Style.mono(11), Style.ink3))
        m.append(NSAttributedString(string: "   "))
        m.append(Style.caps("Own", Style.mono(10, .semibold), Style.accent))
        meta.attributedText = m
        if !name.isFirstResponder, name.text != o.name { name.text = o.name }
        let list = o.presets ?? []
        if list != presetNames {
            presetNames = list
            presets.arrangedSubviews.forEach { $0.removeFromSuperview() }
            for p in list {
                let b = UIButton(type: .custom)
                b.layer.cornerRadius = 8
                b.layer.cornerCurve = .continuous
                b.layer.borderWidth = 1
                // 12 points either side of the title (contentEdgeInsets is long deprecated).
                let w = Style.caps(p, Style.mono(11, .medium), Style.ink2).size().width
                b.widthAnchor.constraint(equalToConstant: ceil(w) + 24).isActive = true
                b.heightAnchor.constraint(equalToConstant: 36).isActive = true
                b.addAction(UIAction { [weak self] _ in self?.onPreset(p) }, for: .touchUpInside)
                presets.addArrangedSubview(b)
            }
        }
        for (b, p) in zip(presets.arrangedSubviews.compactMap { $0 as? UIButton }, list) {
            let on = (o.name ?? "") == p
            b.setAttributedTitle(Style.caps(p, Style.mono(11, .medium), on ? Style.accent : Style.ink2), for: .normal)
            b.backgroundColor = on ? Style.accentSoft : .clear
            b.layer.borderColor = (on ? Style.accent : Style.rule2).resolvedColor(with: traitCollection).cgColor
        }
        text.attributedText = Style.text(o.text ?? "", Style.body(15), Style.ink2)
        let c = NSMutableAttributedString(string: "\(o.exercises?.count ?? 0)", attributes: [
            .font: Style.mono(15, .semibold), .foregroundColor: Style.ink])
        c.append(Style.caps(" exercises   ", Style.mono(11), Style.ink3))
        c.append(NSAttributedString(string: o.logged ?? "0", attributes: [.font: Style.mono(15, .semibold), .foregroundColor: Style.accent]))
        c.append(NSAttributedString(string: "/" + (o.of ?? "0"), attributes: [.font: Style.mono(13), .foregroundColor: Style.ink3]))
        c.append(Style.caps(" logged", Style.mono(11), Style.ink3))
        counts.attributedText = c
    }
}

/// How long and how hard: all a class needs, and optional with sets logged.
final class OwnTimeCard: CardView {
    var onMinutes: (String) -> Void = { _ in }
    var onEffort: (Int) -> Void = { _ in }
    var onFocus: (UIView) -> Void = { _ in }
    let minutes = EntryBox(caption: nil, unit: "min", fixed: nil)
    private let effort = EffortGrid()
    private let read = Style.label(Style.mono(12, .medium), Style.ink3, lines: 1)

    init(keys: UIView?) {
        super.init(frame: .zero)
        let head = Style.label(Style.mono(11), Style.ink3, lines: 1)
        let h = NSMutableAttributedString(attributedString: Style.caps("Time and effort", Style.mono(11, .semibold), Style.ink))
        h.append(NSAttributedString(string: "   "))
        h.append(Style.caps("~30 min after", Style.mono(10), Style.ink3))
        head.attributedText = h
        minutes.field.keyboardType = .numberPad
        minutes.field.inputAccessoryView = keys
        minutes.field.accessibilityLabel = "Minutes"
        minutes.field.addAction(UIAction { [weak self] _ in self?.onMinutes(self?.minutes.field.text ?? "") }, for: .editingChanged)
        minutes.field.addAction(UIAction { [weak self] _ in if let self { self.onFocus(self.minutes) } }, for: .editingDidBegin)
        minutes.widthAnchor.constraint(equalToConstant: 100).isActive = true
        minutes.heightAnchor.constraint(equalToConstant: 50).isActive = true
        let note = Style.label(Style.body(13), Style.ink3)
        note.text = "How long, and how hard the whole thing felt. All a class needs; optional with sets logged."
        let row = Style.stack(.horizontal, 12, [minutes, note])
        row.alignment = .center
        effort.onPick = { [weak self] v in self?.onEffort(v) }
        let col = Style.stack(.vertical, 10, [head, row, effort, read])
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ o: TrainOwn) {
        minutes.set(o.minutes ?? "", hint: "–")
        effort.set(o.effort)
        read.text = o.read
        read.textColor = o.effort == nil ? Style.ink3 : Style.accent
    }
}

// MARK: - Debrief

/// The debrief after a save: waiting for the watch, arriving, or done with its thread.
final class DebriefCard: CardView {
    var onDismiss: () -> Void = {}
    var onWatch: () -> Void = {}
    var onNow: () -> Void = {}
    var onAsk: (String) -> Void = { _ in }
    let ask = UITextField()
    private let body = Style.stack(.vertical, 12)
    private let askRow = UIView()
    private let send = UIButton(type: .system)
    private var shown: TrainDebrief?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isHidden = true
        let head = Style.label(Style.mono(11), Style.ink3, lines: 1)
        head.attributedText = Style.caps("Debrief", Style.mono(11, .semibold), Style.accent)
        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark"), for: .normal)
        close.tintColor = Style.ink3
        close.accessibilityLabel = "Dismiss"
        close.addAction(UIAction { [weak self] _ in self?.onDismiss() }, for: .touchUpInside)
        close.setContentHuggingPriority(.required, for: .horizontal)
        let top = Style.stack(.horizontal, 8, [head, close])
        top.alignment = .center

        ask.placeholder = "Reply or ask…"
        ask.font = Style.body(15)
        ask.textColor = Style.ink
        ask.tintColor = Style.accent
        ask.returnKeyType = .send
        ask.backgroundColor = Style.ground
        ask.layer.cornerRadius = 10
        ask.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        ask.leftViewMode = .always
        ask.addAction(UIAction { [weak self] _ in self?.submit() }, for: .editingDidEndOnExit)
        send.setImage(UIImage(systemName: "arrow.up.circle.fill"), for: .normal)
        send.tintColor = Style.accent
        send.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 28), forImageIn: .normal)
        send.accessibilityLabel = "Send"
        send.addAction(UIAction { [weak self] _ in self?.submit() }, for: .touchUpInside)
        let row = Style.stack(.horizontal, 8, [ask, send])
        row.alignment = .center
        ask.heightAnchor.constraint(equalToConstant: 44).isActive = true
        send.setContentHuggingPriority(.required, for: .horizontal)
        askRow.addSubview(row)
        row.pin(to: askRow)

        let col = Style.stack(.vertical, 12, [top, body, askRow])
        addSubview(col)
        col.pin(to: self, inset: UIEdgeInsets(top: 10, left: 14, bottom: 14, right: 10))
    }

    required init?(coder: NSCoder) { return nil }

    private func submit() {
        let q = (ask.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        ask.text = ""
        ask.resignFirstResponder()
        onAsk(q)
    }

    func update(_ d: TrainDebrief?) {
        isHidden = d == nil
        guard let d, d != shown else { return }
        shown = d
        body.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let kind = d.kind ?? "text"
        askRow.isHidden = kind != "thread"
        ask.isEnabled = !(d.pending ?? false)
        send.isEnabled = ask.isEnabled
        switch kind {
        case "watch":
            body.addArrangedSubview(Style.label(Style.body(15), Style.ink2).with(d.text ?? ""))
            let st = Style.label(Style.mono(12, .medium), d.ok == true ? Style.accent : Style.ink3)
            st.text = d.status
            body.addArrangedSubview(st)
            let buttons = Style.stack(.horizontal, 16, [
                link("Send watch data", { [weak self] in self?.onWatch() }),
                link("Get the debrief →", { [weak self] in self?.onNow() }),
            ])
            buttons.alignment = .leading
            let wrap = Style.stack(.vertical, 0, [buttons])
            wrap.alignment = .leading
            body.addArrangedSubview(wrap)
        case "loading":
            let spin = UIActivityIndicatorView(style: .medium)
            spin.startAnimating()
            spin.setContentHuggingPriority(.required, for: .horizontal)
            let row = Style.stack(.horizontal, 10, [spin, Style.label(Style.body(15), Style.ink2).with(d.text ?? "")])
            row.alignment = .center
            body.addArrangedSubview(row)
        case "error":
            body.addArrangedSubview(Style.label(Style.body(15), Style.red).with(d.text ?? ""))
        case "thread":
            for m in d.thread ?? [] {
                if m.role == "coach" {
                    DebriefCard.paragraphs(m.text ?? "").forEach { body.addArrangedSubview($0) }
                } else {
                    let you = SideNote(label: "You", color: Style.ink3)
                    you.set(m.text ?? "")
                    body.addArrangedSubview(you)
                }
            }
            if d.pending == true {
                body.addArrangedSubview(Style.label(Style.body(15), Style.ink3).with("Thinking…"))
            }
        default:
            DebriefCard.paragraphs(d.text ?? "").forEach { body.addArrangedSubview($0) }
        }
    }

    private func link(_ title: String, _ action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.setAttributedTitle(Style.caps(title, Style.mono(12, .semibold), Style.accent), for: .normal)
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return b
    }

    /// The Worker writes "Label: text" paragraphs, as the page's renderDebrief() reads them.
    static func paragraphs(_ text: String) -> [UIView] {
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return parts.map { para in
            let l = Style.label(Style.body(16), Style.ink)
            if let colon = para.firstIndex(of: ":"), para.distance(from: para.startIndex, to: colon) <= 23,
               para[para.startIndex..<colon].allSatisfy({ $0.isLetter || $0 == " " }),
               para.first?.isLetter == true {
                let t = NSMutableAttributedString(attributedString: Style.caps(String(para[..<colon]), Style.mono(10, .semibold), Style.accent, kern: 1.3))
                t.append(NSAttributedString(string: "\n"))
                let rest = para[para.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                t.append(Style.text(rest, Style.body(16), Style.ink, lineHeight: 1.35))
                l.attributedText = t
            } else {
                l.attributedText = Style.text(para, Style.body(16), Style.ink, lineHeight: 1.35)
            }
            return l
        }
    }
}
