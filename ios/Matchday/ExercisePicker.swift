import UIKit

/// Any exercise (build 13): every one in the log, the history and the programme, newest
/// first, with when and how it was last done (the page's list,
/// `window.matchdayTrain.exercises()`), searchable, and a typed name that isn't there yet
/// can be added. Swaps a slot for today, or adds to the own workout.
@MainActor
final class ExercisePicker: UITableViewController, UISearchResultsUpdating {
    private let all: [TrainExercise]
    private let picked: (String) -> Void
    private var shown: [TrainExercise] = []
    private var typed = ""
    private let search = UISearchController(searchResultsController: nil)

    init(title: String, exercises: [TrainExercise], picked: @escaping (String) -> Void) {
        all = exercises.filter { !($0.name ?? "").isEmpty }
        self.picked = picked
        super.init(style: .insetGrouped)
        self.title = title
        shown = all
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.backgroundColor = Style.ground
        tableView.keyboardDismissMode = .onDrag
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = "Search, or type a new one"
        search.searchBar.autocapitalizationType = .words
        search.searchBar.tintColor = Style.accent
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Cancel only as a sheet's first screen; pushed from a slot's sheet it has Back.
        if navigationController?.viewControllers.first === self, navigationItem.leftBarButtonItem == nil {
            navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
                self?.dismiss(animated: true)
            })
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        search.searchBar.becomeFirstResponder()
    }

    func updateSearchResults(for searchController: UISearchController) {
        typed = (searchController.searchBar.text ?? "").trimmingCharacters(in: .whitespaces)
        let words = typed.lowercased().split(separator: " ").map(String.init)
        shown = words.isEmpty ? all : all.filter { e in
            let n = (e.name ?? "").lowercased()
            return words.allSatisfy { n.contains($0) }
        }
        tableView.reloadData()
    }

    /// A typed name with no exercise of exactly that name: offered as a new one.
    private var newName: String? {
        guard !typed.isEmpty, !all.contains(where: { ($0.name ?? "").lowercased() == typed.lowercased() }) else { return nil }
        return ExercisePicker.tidy(typed)
    }

    /// "cable lateral raise" → "Cable Lateral Raise", as the page does it: the log's names are
    /// in title case. A name typed with capitals of its own is left alone.
    static func tidy(_ name: String) -> String {
        let clean = name.split(whereSeparator: { $0 == " " }).joined(separator: " ")
        guard clean == clean.lowercased() else { return clean }
        return clean.split(separator: " ").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 2 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? (newName == nil ? 0 : 1) : shown.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 1 && !shown.isEmpty ? (typed.isEmpty ? "Most recent first" : nil) : nil
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ex") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "ex")
        cell.backgroundColor = Style.surface
        if indexPath.section == 0 {
            cell.textLabel?.attributedText = NSAttributedString(string: "Add “\(newName ?? "")”", attributes: [
                .font: Style.display(21, semibold: true), .foregroundColor: Style.accent])
            cell.detailTextLabel?.attributedText = Style.caps("New: not in the log yet", Style.mono(10), Style.ink3)
        } else {
            let e = shown[indexPath.row]
            cell.textLabel?.attributedText = NSAttributedString(string: e.name ?? "", attributes: [
                .font: Style.display(21, semibold: true), .foregroundColor: Style.ink])
            cell.detailTextLabel?.attributedText = NSAttributedString(string: e.seen ?? "", attributes: [
                .font: Style.mono(11), .foregroundColor: Style.ink3])
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let name = indexPath.section == 0 ? newName : shown[indexPath.row].name
        guard let name, !name.isEmpty else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        // From whatever presented the sheet: dismissing from here, with the search up, would
        // take down only the search.
        guard let host = navigationController?.presentingViewController ?? presentingViewController else {
            return picked(name)
        }
        host.dismiss(animated: true) { [picked] in picked(name) }
    }
}
