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

/// One slot, as Strong draws an exercise (build 14): its number and kind, what to do, last
/// time as dated rows, the review, then a row per set (previous, kg, reps, tick) and
/// "+ Add set". The ··· menu holds a set more or fewer, the swaps, and taking it out for
/// today. The numbers in grey are the page's pre-fill; the tick takes them.
final class SlotCard: CardView {
    var onKg: (Int, String) -> Void = { _, _ in }
    var onRep: (Int, String) -> Void = { _, _ in }
    var onTick: (Int) -> Void = { _ in }
    /// Last time's set into set k (a tap on Previous), and set k out (a swipe's Delete).
    var onPrev: (Int) -> Void = { _ in }
    var onDelete: (Int) -> Void = { _ in }
    var onSets: (Int) -> Void = { _ in }
    var onSwap: (String) -> Void = { _ in }
    /// "Any exercise…": the app's picker.
    var onAny: () -> Void = {}
    var onRemove: () -> Void = {}
    var onFocus: (UIView) -> Void = { _ in }
    /// The boxes in order, kg then reps a row, for the keyboard's Next.
    private(set) var fields: [UITextField] = []
    private(set) var done = false
    /// A set in it is ticked: taking it out asks first.
    private(set) var ticked = false
    private(set) var exerciseName = ""

    private let number = Style.label(Style.display(24), Style.ink2, lines: 1)
    private let check = UIImageView(image: UIImage(systemName: "checkmark"))
    private let kick = UIButton(type: .custom)
    private let target = Style.label(Style.mono(13), Style.ink2, lines: 1)
    private let more = UIButton(type: .system)
    private let name = Style.label(Style.display(26), Style.ink)
    private let swapped = Style.label(Style.body(13), Style.amber)
    private let today = Style.label(Style.body(16), Style.ink)
    private let history = HistoryBlock()
    private let why = Style.label(Style.body(14), Style.ink2)
    private let chip = Chip()
    private let reviewLine = Style.label(Style.body(13), Style.ink2)
    private let call = SideNote(label: "Call", color: Style.amber)
    private let unitHead = Style.label(Style.mono(9.5, .medium), Style.ink3, lines: 1)
    private let addSet = UIButton(type: .custom)
    private var rows: [SetRow] = []
    private var reviewRow = UIView()
    private var whyOpen = false

    init(sets count: Int, keys: UIView?) {
        super.init(frame: .zero)
        check.tintColor = Style.accent
        check.contentMode = .scaleAspectFit
        check.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)
        check.isHidden = true
        number.setContentHuggingPriority(.required, for: .horizontal)
        check.setContentHuggingPriority(.required, for: .horizontal)

        kick.contentHorizontalAlignment = .leading
        kick.showsMenuAsPrimaryAction = true
        target.textAlignment = .right
        target.setContentCompressionResistancePriority(.required, for: .horizontal)
        more.setImage(UIImage(systemName: "ellipsis"), for: .normal)
        more.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold), forImageIn: .normal)
        more.tintColor = Style.ink2
        more.accessibilityLabel = "Exercise options"
        more.showsMenuAsPrimaryAction = true
        more.setContentHuggingPriority(.required, for: .horizontal)
        more.widthAnchor.constraint(equalToConstant: 34).isActive = true
        let top = Style.stack(.horizontal, 8, [number, check, kick, target, more])
        top.alignment = .center
        top.setCustomSpacing(3, after: number)
        top.setCustomSpacing(10, after: check)

        history.onWhy = { [weak self] in self?.toggleWhy() }
        why.isHidden = true

        chip.setContentHuggingPriority(.required, for: .horizontal)
        let review = Style.stack(.horizontal, 8, [chip, reviewLine])
        review.alignment = .firstBaseline
        reviewRow = review

        // The set table: its heads, then a row a set.
        let head = Style.stack(.horizontal, 6, [
            SlotCard.head("Set", width: 24, center: true),
            SlotCard.head("Previous", width: nil, center: false),
            unitHead,
            SlotCard.head("Reps", width: SetRow.repsWidth, center: true),
            SlotCard.headCheck(),
        ])
        unitHead.textAlignment = .center
        unitHead.widthAnchor.constraint(equalToConstant: SetRow.kgWidth).isActive = true
        head.isLayoutMarginsRelativeArrangement = true
        head.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 3)
        let table = Style.stack(.vertical, 3, [head])
        table.setCustomSpacing(5, after: head)
        for k in 0..<count {
            let row = SetRow(number: k + 1, keys: keys)
            row.onKg = { [weak self] v in self?.onKg(k, v) }
            row.onRep = { [weak self] v in self?.onRep(k, v) }
            row.onTick = { [weak self] in self?.tick(k) }
            row.onPrev = { [weak self] in self?.onPrev(k) }
            row.onDelete = { [weak self] in self?.onDelete(k) }
            row.canDelete = count > 1
            row.onFocus = { [weak self] v in self?.onFocus(v) }
            rows.append(row)
            fields.append(row.kg.field)
            fields.append(row.reps.field)
            table.addArrangedSubview(row)
        }

        addSet.backgroundColor = Style.surface2
        addSet.layer.cornerRadius = 8
        addSet.layer.cornerCurve = .continuous
        addSet.setAttributedTitle(Style.caps("+ Add set", Style.mono(11, .medium), Style.ink2), for: .normal)
        addSet.setAttributedTitle(Style.caps("Ten sets", Style.mono(11, .medium), Style.ink3), for: .disabled)
        addSet.isEnabled = count < 10
        addSet.heightAnchor.constraint(equalToConstant: 34).isActive = true
        addSet.addAction(UIAction { [weak self] _ in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.onSets(1)
        }, for: .touchUpInside)

        let main = Style.stack(.vertical, 8, [top, name, swapped, today, history, why, review, call, table, addSet])
        main.setCustomSpacing(2, after: top)
        main.setCustomSpacing(12, after: call)
        main.setCustomSpacing(12, after: review)
        main.setCustomSpacing(6, after: table)
        addSubview(main)
        main.pin(to: self, inset: UIEdgeInsets(top: 12, left: 14, bottom: 14, right: 10))
    }

    required init?(coder: NSCoder) { return nil }

    private static func head(_ text: String, width: CGFloat?, center: Bool) -> UILabel {
        let l = Style.label(Style.mono(9.5, .medium), Style.ink3, lines: 1)
        l.attributedText = Style.caps(text, Style.mono(9.5, .medium), Style.ink3)
        l.textAlignment = center ? .center : .left
        if let width { l.widthAnchor.constraint(equalToConstant: width).isActive = true }
        else { l.setContentHuggingPriority(.defaultLow, for: .horizontal) }
        return l
    }

    private static func headCheck() -> UIView {
        let i = UIImageView(image: UIImage(systemName: "checkmark"))
        i.tintColor = Style.ink3
        i.contentMode = .center
        i.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 10, weight: .bold)
        i.widthAnchor.constraint(equalToConstant: SetRow.tickWidth).isActive = true
        return i
    }

    func update(_ x: TrainSlot) {
        isHidden = x.hidden ?? false
        exerciseName = x.name ?? ""
        number.text = "\(x.no ?? ((x.i ?? 0) + 1))"
        done = x.done ?? false
        check.isHidden = !done
        number.textColor = done ? Style.accent : Style.ink2
        border = done ? Style.accent : Style.rule
        let sets = x.sets ?? []
        ticked = sets.contains { $0.done == true }

        // The kick: a programme slot's swaps (its own choices, then any exercise); an added
        // or own exercise just says so.
        let options = x.options ?? []
        let swappable = !options.isEmpty
        let kickText = NSMutableAttributedString(attributedString: Style.caps(
            x.kick ?? "", Style.mono(11, .semibold), x.anchor == true ? Style.accent : Style.ink3, kern: 1.3))
        if swappable {
            kickText.append(NSAttributedString(string: "  ⇄", attributes: [.font: Style.mono(12, .semibold), .foregroundColor: Style.accent]))
            kick.menu = UIMenu(title: "Swap for today", children: swapItems(options))
        } else {
            kick.menu = nil
        }
        kick.isUserInteractionEnabled = swappable
        kick.setAttributedTitle(kickText, for: .normal)
        more.menu = moreMenu(x, count: sets.count, options: options)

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
        let hasWhy = !(x.why ?? "").isEmpty
        history.update(x.history ?? [], why: hasWhy, whyOpen: whyOpen)
        history.isHidden = (x.history ?? []).isEmpty && !hasWhy
        why.attributedText = Style.text(x.why ?? "", Style.body(14), Style.ink2, lineHeight: 1.35)
        why.isHidden = !whyOpen || !hasWhy
        if let r = x.review {
            chip.set(r.word ?? "", status: r.status ?? "", top: r.top ?? false)
            reviewLine.attributedText = Style.text(r.line ?? "", Style.body(13), Style.ink2, lineHeight: 1.3)
            reviewRow.isHidden = false
        } else {
            reviewRow.isHidden = true
        }
        call.set(x.call ?? "", size: 14)
        call.isHidden = (x.call ?? "").isEmpty

        unitHead.attributedText = Style.caps(x.unit ?? "kg", Style.mono(9.5, .medium), Style.ink3)
        for (k, row) in rows.enumerated() where k < sets.count { row.update(sets[k]) }
        addSet.isEnabled = rows.count < 10
    }

    private func swapItems(_ options: [TrainOption]) -> [UIMenuElement] {
        let choices: [UIMenuElement] = options.map { o in
            let name = o.name ?? ""
            let tags: [String?] = [o.prescribed == true ? "Prescribed" : nil, o.seen]
            let sub = tags.compactMap { $0 }.filter { !$0.isEmpty }
            return UIAction(title: name, subtitle: sub.isEmpty ? nil : sub.joined(separator: " · "),
                            state: o.active == true ? .on : .off) { [weak self] _ in self?.onSwap(name) }
        }
        let anything = UIAction(title: "Any exercise…", subtitle: "Search everything you've logged, or add one",
                                image: UIImage(systemName: "magnifyingglass")) { [weak self] _ in self?.onAny() }
        return [
            UIMenu(title: "", options: .displayInline, children: choices),
            UIMenu(title: "", options: .displayInline, children: [anything]),
        ]
    }

    /// Strong's ···: sets, swap, out.
    private func moreMenu(_ x: TrainSlot, count: Int, options: [TrainOption]) -> UIMenu {
        let sets: [UIMenuElement] = [
            UIAction(title: "Add a set", image: UIImage(systemName: "plus"),
                     attributes: count < 10 ? [] : [.disabled]) { [weak self] _ in self?.onSets(1) },
            UIAction(title: "Remove the last set", image: UIImage(systemName: "minus"),
                     attributes: count > 1 ? [] : [.disabled]) { [weak self] _ in self?.onSets(-1) },
        ]
        let swap: UIMenuElement
        if options.isEmpty {
            swap = UIAction(title: "Replace exercise…", image: UIImage(systemName: "arrow.left.arrow.right")) { [weak self] _ in self?.onAny() }
        } else {
            swap = UIMenu(title: "Swap for today", image: UIImage(systemName: "arrow.left.arrow.right"), children: swapItems(options))
        }
        let leave = x.own == true || x.added == true
        let out = UIAction(title: leave ? "Remove exercise" : "Out for today",
                           image: UIImage(systemName: leave ? "trash" : "minus.circle"),
                           attributes: .destructive) { [weak self] _ in self?.onRemove() }
        return UIMenu(children: [
            UIMenu(title: "", options: .displayInline, children: sets),
            UIMenu(title: "", options: .displayInline, children: [swap]),
            UIMenu(title: "", options: .displayInline, children: [out]),
        ])
    }

    /// A tick with nothing to take (no reps typed, no grey number) types the reps instead.
    private func tick(_ k: Int) {
        guard k < rows.count else { return }
        let row = rows[k]
        if !row.isDone, row.reps.isEmpty, !row.reps.hasNumberHint {
            row.reps.field.becomeFirstResponder()
            return
        }
        if row.isDone { UISelectionFeedbackGenerator().selectionChanged() }
        else { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        onTick(k)
    }

    private func toggleWhy() {
        whyOpen.toggle()
        why.isHidden = !whyOpen
        history.setWhy(open: whyOpen)
    }
}

/// A slot out for today: its number, its name struck through, and Put back.
final class RemovedCard: CardView {
    var onRestore: () -> Void = {}
    private let number = Style.label(Style.display(22), Style.ink3, lines: 1)
    private let name = Style.label(Style.body(15), Style.ink3, lines: 2)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        border = Style.rule2
        let back = UIButton(type: .system)
        back.setAttributedTitle(Style.caps("Put back", Style.mono(11, .semibold), Style.accent), for: .normal)
        back.setContentHuggingPriority(.required, for: .horizontal)
        back.setContentCompressionResistancePriority(.required, for: .horizontal)
        back.addAction(UIAction { [weak self] _ in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.onRestore()
        }, for: .touchUpInside)
        number.setContentHuggingPriority(.required, for: .horizontal)
        let row = Style.stack(.horizontal, 10, [number, name, back])
        row.alignment = .center
        addSubview(row)
        row.pin(to: self, inset: UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 12))
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ x: TrainSlot) {
        isHidden = x.hidden ?? false
        number.text = "\(x.no ?? ((x.i ?? 0) + 1))"
        let t = NSMutableAttributedString(string: x.name ?? "", attributes: [
            .font: Style.body(15, .medium), .foregroundColor: Style.ink3,
            .strikethroughStyle: NSUnderlineStyle.single.rawValue])
        t.append(NSAttributedString(string: " · out for today", attributes: [.font: Style.body(14), .foregroundColor: Style.ink3]))
        name.attributedText = t
    }
}

/// Last time, as the page draws it: a row a date, the loads in bold, an arrow between a
/// day's loads, an aside under its row. Three rows, then "N more".
final class HistoryBlock: UIView {
    var onWhy: () -> Void = {}
    private let rowsStack = Style.stack(.vertical, 0)
    private let whyButton = UIButton(type: .custom)
    private let moreButton = UIButton(type: .custom)
    private var moreRow = UIView()
    private var shown: [TrainHistoryRow] = []
    private var open = false
    private static let shownRows = 3

    override init(frame: CGRect) {
        super.init(frame: frame)
        let label = Style.label(Style.mono(9.5, .medium), Style.ink3, lines: 1)
        label.attributedText = Style.caps("Last time", Style.mono(9.5, .medium), Style.ink3)
        whyButton.setContentHuggingPriority(.required, for: .horizontal)
        whyButton.addAction(UIAction { [weak self] _ in self?.onWhy() }, for: .touchUpInside)
        setWhy(open: false)
        let head = Style.stack(.horizontal, 8, [label, UIView(), whyButton])
        head.alignment = .center
        moreButton.contentHorizontalAlignment = .leading
        moreButton.addAction(UIAction { [weak self] _ in self?.toggleMore() }, for: .touchUpInside)
        let indent = UIView()
        indent.widthAnchor.constraint(equalToConstant: 58).isActive = true
        moreRow = Style.stack(.horizontal, 0, [indent, moreButton])
        let all = Style.stack(.vertical, 2, [head, rowsStack, moreRow])
        addSubview(all)
        all.pin(to: self)
    }

    required init?(coder: NSCoder) { return nil }

    func setWhy(open: Bool) {
        whyButton.setAttributedTitle(Style.caps(open ? "Hide" : "Why", Style.mono(10, .semibold), Style.ink3), for: .normal)
    }

    func update(_ rows: [TrainHistoryRow], why: Bool, whyOpen: Bool) {
        whyButton.isHidden = !why
        setWhy(open: whyOpen)
        guard rows != shown else { return }
        shown = rows
        rowsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (k, r) in rows.enumerated() { rowsStack.addArrangedSubview(HistoryBlock.row(r, first: k == 0)) }
        draw()
    }

    private func toggleMore() {
        open.toggle()
        UIView.animate(withDuration: 0.2) { self.draw() }
    }

    private func draw() {
        for (k, v) in rowsStack.arrangedSubviews.enumerated() { v.isHidden = !open && k >= HistoryBlock.shownRows }
        let extra = shown.count - HistoryBlock.shownRows
        moreRow.isHidden = extra <= 0
        moreButton.setAttributedTitle(Style.caps(open ? "Fewer" : "\(max(extra, 0)) more", Style.mono(10, .medium), Style.ink3), for: .normal)
    }

    private static func row(_ r: TrainHistoryRow, first: Bool) -> UIView {
        let date = Style.label(Style.mono(11), Style.ink3, lines: 1)
        date.text = r.date
        date.widthAnchor.constraint(equalToConstant: 48).isActive = true
        let text = Style.label(Style.mono(12.5), Style.ink2)
        let t = NSMutableAttributedString()
        for (k, g) in (r.groups ?? []).enumerated() {
            if k > 0 { t.append(NSAttributedString(string: "  →  ", attributes: [.font: Style.mono(12), .foregroundColor: Style.ink3])) }
            if let load = g.load, !load.isEmpty {
                t.append(NSAttributedString(string: load, attributes: [.font: Style.mono(12.5, .semibold), .foregroundColor: Style.ink]))
                t.append(NSAttributedString(string: " × " + (g.reps ?? ""), attributes: [.font: Style.mono(12.5), .foregroundColor: Style.ink2]))
            }
            if let tag = g.tag, !tag.isEmpty {
                let lead = (g.load ?? "").isEmpty ? "" : " "
                t.append(NSAttributedString(string: lead + tag, attributes: [.font: Style.mono(12), .foregroundColor: Style.ink3]))
            }
        }
        if let note = r.note, !note.isEmpty {
            t.append(NSAttributedString(string: "\n" + note, attributes: [.font: Style.body(12), .foregroundColor: Style.ink3]))
        }
        let para = NSMutableParagraphStyle()
        para.lineHeightMultiple = 1.25
        t.addAttribute(.paragraphStyle, value: para, range: NSRange(location: 0, length: t.length))
        text.attributedText = t
        let line = Style.stack(.horizontal, 10, [date, text])
        line.alignment = .firstBaseline
        let rule = UIView()
        rule.backgroundColor = Style.rule
        rule.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        rule.isHidden = first
        let wrap = Style.stack(.vertical, 6, [rule, line])
        wrap.isLayoutMarginsRelativeArrangement = true
        wrap.directionalLayoutMargins = NSDirectionalEdgeInsets(top: first ? 2 : 0, leading: 0, bottom: 6, trailing: 0)
        return wrap
    }
}

/// A set: its number, last time's set, kg and reps, and the tick. Green once ticked. As in
/// Strong (build 15): a tap on last time's set fills the row, and a swipe left shows
/// Delete.
final class SetRow: UIView {
    static let kgWidth: CGFloat = 70
    static let repsWidth: CGFloat = 56
    static let tickWidth: CGFloat = 44
    static let deleteWidth: CGFloat = 84
    var onKg: (String) -> Void = { _ in }
    var onRep: (String) -> Void = { _ in }
    var onTick: () -> Void = {}
    var onPrev: () -> Void = {}
    var onDelete: () -> Void = {}
    var onFocus: (UIView) -> Void = { _ in }
    /// The only set left can't be swiped out.
    var canDelete = true { didSet { pan.isEnabled = canDelete } }
    let kg = SetBox(decimal: true)
    let reps = SetBox(decimal: false)
    private(set) var isDone = false
    private var canFill = false
    private let content = UIView()
    private let tint = UIView()
    private let number = Style.label(Style.mono(13, .semibold), Style.ink2, lines: 1)
    private let prev = Style.label(Style.mono(12), Style.ink3, lines: 1)
    private let tickButton = UIButton(type: .custom)
    private let deleteButton = UIButton(type: .custom)
    private lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(panned(_:)))
    private lazy var closeTap = UITapGestureRecognizer(target: self, action: #selector(closeTapped))
    private var openOffset: CGFloat = 0

    init(number n: Int, keys: UIView?) {
        super.init(frame: .zero)
        layer.cornerRadius = 10
        layer.cornerCurve = .continuous
        clipsToBounds = true

        // Behind the row: Delete, shown as the row slides left.
        deleteButton.backgroundColor = Style.red
        deleteButton.setAttributedTitle(Style.caps("Delete", Style.mono(11, .semibold), .white), for: .normal)
        deleteButton.accessibilityLabel = "Delete set \(n)"
        deleteButton.addAction(UIAction { [weak self] _ in
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            self?.setOpen(false, animated: false)
            self?.onDelete()
        }, for: .touchUpInside)
        addSubview(deleteButton)
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            deleteButton.topAnchor.constraint(equalTo: topAnchor),
            deleteButton.bottomAnchor.constraint(equalTo: bottomAnchor),
            deleteButton.trailingAnchor.constraint(equalTo: trailingAnchor),
            deleteButton.widthAnchor.constraint(equalToConstant: SetRow.deleteWidth),
        ])

        // The row itself, opaque over Delete; `tint` greens it once ticked.
        content.backgroundColor = Style.surface
        addSubview(content)
        content.pin(to: self)
        content.addSubview(tint)
        tint.pin(to: content)

        number.text = "\(n)"
        number.textAlignment = .center
        number.widthAnchor.constraint(equalToConstant: 24).isActive = true
        prev.lineBreakMode = .byTruncatingTail
        prev.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        prev.setContentHuggingPriority(.defaultLow, for: .horizontal)
        prev.isUserInteractionEnabled = true
        prev.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(prevTapped)))
        for (box, label) in [(kg, "kg"), (reps, "reps")] {
            box.field.inputAccessoryView = keys
            box.field.accessibilityLabel = "Set \(n) \(label)"
            box.field.addAction(UIAction { [weak self, weak box] _ in
                if let box { self?.onFocus(box) }
            }, for: .editingDidBegin)
        }
        kg.field.addAction(UIAction { [weak self] _ in self?.onKg(self?.kg.field.text ?? "") }, for: .editingChanged)
        reps.field.addAction(UIAction { [weak self] _ in self?.onRep(self?.reps.field.text ?? "") }, for: .editingChanged)
        kg.widthAnchor.constraint(equalToConstant: SetRow.kgWidth).isActive = true
        reps.widthAnchor.constraint(equalToConstant: SetRow.repsWidth).isActive = true

        tickButton.layer.cornerRadius = 9
        tickButton.layer.cornerCurve = .continuous
        tickButton.setImage(UIImage(systemName: "checkmark"), for: .normal)
        tickButton.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 15, weight: .bold), forImageIn: .normal)
        tickButton.accessibilityLabel = "Set \(n) done"
        tickButton.widthAnchor.constraint(equalToConstant: SetRow.tickWidth).isActive = true
        tickButton.addAction(UIAction { [weak self] _ in self?.onTick() }, for: .touchUpInside)

        let row = Style.stack(.horizontal, 6, [number, prev, kg, reps, tickButton])
        row.alignment = .fill
        content.addSubview(row)
        row.pin(to: content, inset: UIEdgeInsets(top: 3, left: 0, bottom: 3, right: 3))
        heightAnchor.constraint(equalToConstant: 46).isActive = true

        addGestureRecognizer(pan)
        closeTap.isEnabled = false
        content.addGestureRecognizer(closeTap)
        draw()
    }

    required init?(coder: NSCoder) { return nil }

    func update(_ s: TrainSet) {
        isDone = s.done ?? false
        canFill = s.fill ?? false
        prev.text = (s.prev ?? "").isEmpty ? "–" : s.prev
        prev.accessibilityTraits = canFill ? [.button] : [.staticText]
        prev.accessibilityHint = canFill ? "Fills this set with last time's" : nil
        kg.set(s.kg ?? "", hint: (s.kgHint ?? "").isEmpty ? "–" : s.kgHint ?? "", done: isDone)
        reps.set(s.reps ?? "", hint: (s.repsHint ?? "").isEmpty ? "–" : s.repsHint ?? "", done: isDone)
        draw()
    }

    private func draw() {
        tint.backgroundColor = isDone ? Style.accentSoft : .clear
        tickButton.backgroundColor = isDone ? Style.accent : Style.surface2
        tickButton.tintColor = isDone ? Style.accentInk : Style.ink2
        tickButton.accessibilityTraits = isDone ? [.button, .selected] : [.button]
    }

    @objc private func prevTapped() {
        guard canFill else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        onPrev()
    }

    // MARK: Swipe for Delete

    /// Only a sideways drag starts the swipe; an up-and-down one is the page scrolling.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === pan else { return super.gestureRecognizerShouldBegin(gestureRecognizer) }
        let v = pan.velocity(in: self)
        return abs(v.x) > abs(v.y) * 1.5 && (v.x < 0 || openOffset < 0)
    }

    @objc private func panned(_ g: UIPanGestureRecognizer) {
        let x = g.translation(in: self).x
        switch g.state {
        case .began, .changed:
            let offset = max(-120, min(0, openOffset + x))
            content.transform = CGAffineTransform(translationX: offset, y: 0)
        case .ended, .cancelled, .failed:
            let offset = content.transform.tx
            let flick = g.velocity(in: self).x < -600
            setOpen(offset < -SetRow.deleteWidth / 2 || (flick && offset < 0), animated: true)
        default:
            break
        }
    }

    @objc private func closeTapped() { setOpen(false, animated: true) }

    func setOpen(_ open: Bool, animated: Bool) {
        openOffset = open ? -SetRow.deleteWidth : 0
        closeTap.isEnabled = open
        let move = { self.content.transform = CGAffineTransform(translationX: self.openOffset, y: 0) }
        if animated {
            UIView.animate(withDuration: 0.2, delay: 0, options: [.curveEaseOut, .allowUserInteraction], animations: move)
        } else {
            move()
        }
    }
}

/// A number box in a set row. Its grey placeholder is the page's pre-fill; in a ticked row
/// it sheds its box, as Strong's do.
final class SetBox: CardView {
    let field = UITextField()
    private var hint = ""

    init(decimal: Bool) {
        super.init(frame: .zero)
        layer.cornerRadius = 8
        backgroundColor = Style.ground
        border = Style.rule2
        field.font = Style.mono(16, .semibold)
        field.textColor = Style.ink
        field.textAlignment = .center
        field.adjustsFontSizeToFitWidth = true
        field.minimumFontSize = 11
        field.tintColor = Style.accent
        field.keyboardType = decimal ? .decimalPad : .numberPad
        addSubview(field)
        field.pin(to: self, inset: UIEdgeInsets(top: 0, left: 3, bottom: 0, right: 3))
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapToType)))
    }

    required init?(coder: NSCoder) { return nil }

    var isEmpty: Bool { (field.text ?? "").isEmpty }
    /// The grey number is a number a tick can take.
    var hasNumberHint: Bool { Double(hint) != nil }

    @objc private func tapToType() { field.becomeFirstResponder() }

    /// What the page has; left alone while it is being typed in.
    func set(_ value: String, hint h: String, done: Bool) {
        hint = h
        if !field.isFirstResponder, field.text != value { field.text = value }
        field.attributedPlaceholder = NSAttributedString(string: h, attributes: [
            .font: Style.mono(h.count > 4 ? 12 : 16), .foregroundColor: Style.ink3])
        backgroundColor = done ? .clear : Style.ground
        border = done ? .clear : Style.rule2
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
