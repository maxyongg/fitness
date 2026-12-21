import UIKit

/// A slot's sheet (build 16): what a tap on its kind opens, in place of the ··· menu and
/// the page's own sheet. The slot's own choices (its exercise, its alternatives, today's
/// swap, the one on today ticked), then any exercise (the picker, pushed in the same sheet),
/// then out for today. An added or own exercise has no choices: replace it, or remove it.
/// Build 26: "Superset with…" (a list of the other exercises, pushed in the same sheet) and,
/// in one, leaving it.
/// A system sheet, half height to start, dragged up for more or down to close.
@MainActor
final class SlotSheet: UITableViewController {
    private let slot: TrainSlot
    private let options: [TrainOption]
    private let exercises: () async -> [TrainExercise]
    private let swap: (String) -> Void
    private let remove: () -> Void
    /// Supersets (build 26): the other exercises it could be done with, one picked from
    /// them (added, or taken out if in it already), and leaving its own.
    private let partners: [TrainSupersetOption]
    private let join: (TrainSupersetOption) -> Void
    private let leave: () -> Void

    init(slot: TrainSlot, exercises: @escaping () async -> [TrainExercise],
         swap: @escaping (String) -> Void, remove: @escaping () -> Void,
         join: @escaping (TrainSupersetOption) -> Void = { _ in }, leave: @escaping () -> Void = {}) {
        self.slot = slot
        options = (slot.options ?? []).filter { !($0.name ?? "").isEmpty }
        partners = (slot.superset?.options ?? []).filter { $0.i != nil && !($0.name ?? "").isEmpty }
        self.exercises = exercises
        self.swap = swap
        self.remove = remove
        self.join = join
        self.leave = leave
        super.init(style: .insetGrouped)
    }

    private var inSuperset: Bool { !(slot.superset?.pos ?? "").isEmpty }

    required init?(coder: NSCoder) { return nil }

    /// A leftover from another sheet, or an added or own exercise: "Replace".
    private var leaves: Bool { slot.own == true || slot.added == true }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = options.isEmpty ? "Replace exercise" : "Swap for today"
        tableView.backgroundColor = Style.ground
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        let head = Style.label(Style.display(26), Style.ink)
        head.text = slot.name
        let kind = Style.label(Style.body(13, .semibold), slot.anchor == true ? Style.accent : Style.ink3, lines: 1)
        kind.text = slot.kick
        let col = Style.stack(.vertical, 2, [kind, head])
        let wrap = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 76))
        wrap.addSubview(col)
        col.pin(to: wrap, inset: UIEdgeInsets(top: 10, left: 20, bottom: 6, right: 20))
        tableView.tableHeaderView = wrap
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The header's height follows its text (a long name wraps).
        guard let h = tableView.tableHeaderView else { return }
        let size = h.systemLayoutSizeFitting(CGSize(width: tableView.bounds.width, height: 0),
                                             withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        if abs(h.frame.height - size.height) > 1 {
            h.frame.size.height = size.height
            tableView.tableHeaderView = h
        }
    }

    // Sections: the slot's choices (if any), any exercise, supersets (if there's another
    // exercise today), out.
    private enum Part { case choices, any, superset, out }
    private var parts: [Part] {
        (options.isEmpty ? [] : [.choices]) + [.any] + (partners.isEmpty ? [] : [.superset]) + [.out]
    }

    override func numberOfSections(in tableView: UITableView) -> Int { parts.count }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch parts[section] {
        case .choices: return options.count
        case .superset: return inSuperset ? 2 : 1
        default: return 1
        }
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        parts[section] == .choices ? "This slot" : nil
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch parts[section] {
        case .choices: return "For today. A choice that sticks stays chosen next time; anything else is today's only."
        case .superset:
            let how = "Back to back, round by round: the rest starts once the round is done. For today only."
            return inSuperset ? (slot.superset?.label ?? "In a superset") + ". " + how : how
        case .out: return leaves ? nil : "Off today’s sheet, with a way to put it back. The programme doesn’t change."
        default: return nil
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.backgroundColor = Style.surface
        switch parts[indexPath.section] {
        case .choices:
            let o = options[indexPath.row]
            cell.textLabel?.attributedText = NSAttributedString(string: o.name ?? "", attributes: [
                .font: Style.display(21, semibold: true), .foregroundColor: Style.ink])
            let tags = [o.prescribed == true ? "Prescribed" : nil, o.seen].compactMap { $0 }.filter { !$0.isEmpty }
            cell.detailTextLabel?.attributedText = NSAttributedString(string: tags.joined(separator: " · "), attributes: [
                .font: Style.body(13), .foregroundColor: Style.ink3])
            cell.accessoryType = o.active == true ? .checkmark : .none
            cell.tintColor = Style.accent
        case .any:
            var c = cell.defaultContentConfiguration()
            c.text = "Any exercise…"
            c.textProperties.font = Style.body(17)
            c.textProperties.color = Style.ink
            c.secondaryText = "Search everything you’ve logged, or add a new one"
            c.secondaryTextProperties.color = Style.ink3
            c.image = UIImage(systemName: "magnifyingglass")
            c.imageProperties.tintColor = Style.accent
            cell.contentConfiguration = c
            cell.accessoryType = .disclosureIndicator
        case .superset:
            var c = cell.defaultContentConfiguration()
            let first = indexPath.row == 0
            c.text = first ? "Superset with…" : "Leave the superset"
            c.textProperties.font = Style.body(17)
            c.textProperties.color = Style.ink
            if first {
                c.secondaryText = "Do it back to back with another exercise today"
                c.secondaryTextProperties.color = Style.ink3
            }
            c.image = UIImage(systemName: first ? "link" : "link.badge.minus")
                ?? UIImage(systemName: first ? "link" : "minus.circle")
            c.imageProperties.tintColor = Style.accent
            cell.contentConfiguration = c
            cell.accessoryType = first ? .disclosureIndicator : .none
        case .out:
            var c = cell.defaultContentConfiguration()
            c.text = leaves ? "Remove exercise" : "Out for today"
            c.textProperties.font = Style.body(17)
            c.textProperties.color = Style.red
            c.image = UIImage(systemName: leaves ? "trash" : "minus.circle")
            c.imageProperties.tintColor = Style.red
            cell.contentConfiguration = c
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch parts[indexPath.section] {
        case .choices:
            let o = options[indexPath.row]
            guard let name = o.name else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            if o.active == true { return dismiss(animated: true) }
            let swap = self.swap
            dismiss(animated: true) { swap(name) }
        case .any:
            Task { await openPicker() }
        case .superset:
            if indexPath.row == 0 { return openPartners() }
            UISelectionFeedbackGenerator().selectionChanged()
            let leave = self.leave
            dismiss(animated: true) { leave() }
        case .out:
            let remove = self.remove
            dismiss(animated: true) { remove() }
        }
    }

    /// The picker, in this sheet, at full height.
    private func openPicker() async {
        let list = await exercises()
        let picker = ExercisePicker(title: "Any exercise", exercises: list, picked: swap)
        if let sheet = navigationController?.sheetPresentationController {
            sheet.animateChanges { sheet.selectedDetentIdentifier = .large }
        }
        navigationController?.pushViewController(picker, animated: true)
    }

    /// "Superset with…": the other exercises, in this sheet.
    private func openPartners() {
        let list = SupersetPicker(options: partners) { [weak self] o in
            guard let self else { return }
            let join = self.join
            self.dismiss(animated: true) { join(o) }
        }
        if let sheet = navigationController?.sheetPresentationController {
            sheet.animateChanges { sheet.selectedDetentIdentifier = .large }
        }
        navigationController?.pushViewController(list, animated: true)
    }

    /// As a sheet: half height, a grabber, dragged up for more.
    static func present(_ sheet: SlotSheet, from host: UIViewController) {
        let nav = UINavigationController(rootViewController: sheet)
        nav.navigationBar.tintColor = Style.accent
        nav.modalPresentationStyle = .pageSheet
        if let s = nav.sheetPresentationController {
            s.detents = [.medium(), .large()]
            s.prefersGrabberVisible = true
            s.prefersScrollingExpandsWhenScrolledToEdge = true
            s.preferredCornerRadius = 22
        }
        host.present(nav, animated: true)
    }
}

/// "Superset with…" (build 26): every other exercise on today's sheet, in order, ticked if
/// in this one's superset already. A tap adds it, or takes a ticked one out.
@MainActor
final class SupersetPicker: UITableViewController {
    private let options: [TrainSupersetOption]
    private let picked: (TrainSupersetOption) -> Void

    init(options: [TrainSupersetOption], picked: @escaping (TrainSupersetOption) -> Void) {
        self.options = options
        self.picked = picked
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Superset with"
        tableView.backgroundColor = Style.ground
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 1 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { options.count }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "The two sit together on the sheet, and the rest timer waits until both have that round’s set ticked."
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let o = options[indexPath.row]
        let on = o.on ?? false
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.backgroundColor = Style.surface
        var c = cell.defaultContentConfiguration()
        c.text = o.name
        c.textProperties.font = Style.display(21, semibold: true)
        c.textProperties.color = Style.ink
        if on {
            c.secondaryText = "In this superset · tap to take it out"
            c.secondaryTextProperties.font = Style.body(13)
            c.secondaryTextProperties.color = Style.ink3
        }
        cell.contentConfiguration = c
        cell.accessoryType = on ? .checkmark : .none
        cell.tintColor = Style.accent
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        UISelectionFeedbackGenerator().selectionChanged()
        picked(options[indexPath.row])
    }
}
