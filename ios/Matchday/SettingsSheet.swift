import UIKit

/// The settings the page keeps, as they stand: `window.matchdayTrain.settings()`.
struct PageSettings: Decodable {
    var pat: String?
    var pin: String?
    var rest: Int?
    var choices: [Int]?
}

/// Settings (build 16), in place of the page's sheet: the rest timer, the GitHub token
/// and the debrief PIN. The page still keeps them (localStorage, and the Keychain through
/// it), so Safari and the app read the same values; Done hands them back to it.
@MainActor
final class SettingsSheet: UITableViewController, UITextFieldDelegate {
    private var pat: String
    private var pin: String
    private var rest: Int
    private let choices: [Int]
    private let save: (String, String, Int) -> Void
    /// Background import (build 19): whether Health may wake the app, and its last wakes.
    private let wakes: [String]

    private static func wakeLines() -> [String] {
        let refused = Sync.delivery.keys.sorted()
        let head = refused.isEmpty ? [] : ["Not allowed for " + refused.joined(separator: ", ") + ": "
                                           + (Sync.delivery[refused[0]] ?? "")]
        let log = Array(Sync.log.prefix(12))
        return head + (log.isEmpty ? ["Nothing yet. The first shows after the watch hands over a workout or a night."] : log)
    }

    init(_ s: PageSettings, save: @escaping (String, String, Int) -> Void) {
        pat = s.pat ?? ""
        pin = s.pin ?? ""
        rest = s.rest ?? 105
        let list = s.choices ?? [0, 60, 90, 105, 120, 150, 180]
        choices = list.contains(rest) ? list : (list + [rest]).sorted()
        self.save = save
        wakes = SettingsSheet.wakeLines()
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        tableView.backgroundColor = Style.ground
        tableView.keyboardDismissMode = .interactive
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            self?.finish()
        })
    }

    private func finish() {
        view.endEditing(true)
        let (pat, pin, rest, save) = (self.pat, self.pin, self.rest, self.save)
        dismiss(animated: true) { save(pat, pin, rest) }
    }

    /// 1:45, Off.
    static func clock(_ secs: Int) -> String {
        secs <= 0 ? "Off" : "\(secs / 60):" + String(format: "%02d", secs % 60)
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 4 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? choices.count : section == 3 ? wakes.count : 1
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        ["Rest timer", "GitHub token", "Debrief PIN", "Background import"][section]
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        [
            "Counts down after each set you tick, with an alert when it’s up. −15 and +15 change that rest only.",
            "A fine-grained token scoped to maxyongg/fitness, with Contents: Read and write. It saves sessions to the repo.",
            "For the debrief after saving: the same PIN as the Worker’s secret. Both are kept on this phone only.",
            "When the watch hands your phone a workout or a night, Health wakes the app and it sends them to the repo, "
                + "without you opening it. While the phone is locked Health can’t be read, so it tries again later. "
                + "Opening the app still reads as before.",
        ][section]
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.backgroundColor = Style.surface
        if indexPath.section == 3 {
            var c = cell.defaultContentConfiguration()
            c.text = wakes[indexPath.row]
            c.textProperties.font = Style.body(14)
            c.textProperties.color = Style.ink2
            c.textProperties.numberOfLines = 0
            cell.contentConfiguration = c
            cell.selectionStyle = .none
            return cell
        }
        if indexPath.section == 0 {
            let secs = choices[indexPath.row]
            var c = cell.defaultContentConfiguration()
            c.text = SettingsSheet.clock(secs)
            c.textProperties.font = secs == 0 ? Style.body(17) : UIFont.monospacedDigitSystemFont(ofSize: 17, weight: .regular)
            c.textProperties.color = Style.ink
            c.secondaryText = secs == 105 ? "Default" : nil
            c.secondaryTextProperties.color = Style.ink3
            c.prefersSideBySideTextAndSecondaryText = true
            cell.contentConfiguration = c
            cell.accessoryType = secs == rest ? .checkmark : .none
            cell.tintColor = Style.accent
            return cell
        }
        let field = UITextField()
        field.isSecureTextEntry = true
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.spellCheckingType = .no
        field.clearButtonMode = .whileEditing
        field.font = Style.body(17)
        field.textColor = Style.ink
        field.tintColor = Style.accent
        field.delegate = self
        field.tag = indexPath.section
        field.returnKeyType = indexPath.section == 1 ? .next : .done
        if indexPath.section == 1 {
            field.text = pat
            field.placeholder = "github_pat_…"
        } else {
            field.text = pin
            field.placeholder = "PIN"
            field.keyboardType = .asciiCapable
        }
        field.addAction(UIAction { [weak self, weak field] _ in
            guard let self, let field else { return }
            if field.tag == 1 { self.pat = field.text ?? "" } else { self.pin = field.text ?? "" }
        }, for: .editingChanged)
        cell.selectionStyle = .none
        cell.contentView.addSubview(field)
        field.pin(to: cell.contentView, inset: UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 12))
        field.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 3 { return }
        guard indexPath.section == 0 else {
            (tableView.cellForRow(at: indexPath)?.contentView.subviews.first as? UITextField)?.becomeFirstResponder()
            return
        }
        guard choices[indexPath.row] != rest else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        let was = choices.firstIndex(of: rest)
        rest = choices[indexPath.row]
        var rows = [indexPath]
        if let was { rows.append(IndexPath(row: was, section: 0)) }
        tableView.reloadRows(at: rows, with: .none)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField.tag == 1,
           let next = tableView.cellForRow(at: IndexPath(row: 0, section: 2))?.contentView.subviews.first as? UITextField {
            next.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }

    /// As a sheet, full height (the keyboard needs the room), a grabber.
    static func present(_ sheet: SettingsSheet, from host: UIViewController) {
        let nav = UINavigationController(rootViewController: sheet)
        nav.navigationBar.tintColor = Style.accent
        nav.modalPresentationStyle = .pageSheet
        if let s = nav.sheetPresentationController {
            s.detents = [.large()]
            s.prefersGrabberVisible = true
            s.preferredCornerRadius = 22
        }
        host.present(nav, animated: true)
    }
}
