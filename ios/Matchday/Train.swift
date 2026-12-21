import UIKit
import WebKit

/// The Train tab, drawn by the app (build 12) with the page as its engine. From build 14
/// each set is a row (previous, kg, reps, tick) and today's sets and exercises can change.
///
/// The page's own Train view is still there, in the web view underneath this screen: this
/// screen reads it as data (`window.matchdayTrain.state()`, TrainState.swift) and sends
/// back what is tapped or typed (`act`), which the page applies to its own fields and
/// buttons. So drafts, swaps, the short version, saving to the inbox, the debrief and the
/// watch all stay the page's, and a re-prescription, a review or a debrief changes this
/// screen with no build. The page says when anything changed ("train.changed", through the
/// bridge) and this screen reads the state again.
///
/// Build 16: a tap on an exercise's kind opens its own sheet (SlotSheet.swift: swaps, any
/// exercise, out for today; the ··· went), a finished exercise folds to a line, the bar under
/// the sessions fills as sets are ticked, and a tick starts the rest timer (Rest.swift), whose
/// time the page keeps.
///
/// This screen steps aside, and the page's Train shows, when the page says so
/// (`native: false`: TRAIN_NATIVE in index.html, the switch that needs no build), while the
/// page has a sheet of its own up (settings), and before the page has loaded.
@MainActor
final class TrainScreen: Holder {
    private let page: Page
    private let overlay = UIView()
    private let bar = SessionBar()
    private let scroll = UIScrollView()
    private let content = Style.stack(.vertical, 14)
    private let saveButton = UIButton(type: .custom)
    private let debrief = DebriefCard()
    private let status = Style.label(Style.mono(11), Style.ink3)
    private let toastLabel = UILabel()
    private var toastBottom: NSLayoutConstraint?
    private let refresher = UIRefreshControl()
    private let restBar = RestBar()
    /// Wide screens (build 18: the Duo unfolded on its side, any iPhone on its side): the
    /// session's header and its exercises as a list in a pane down the left, the cards down
    /// the right, as the page's own Train had it before Train went native (5825b1e).
    private let side = UIScrollView()
    private let sideContent = Style.stack(.vertical, 22)
    private let sideRule = UIView()
    private let outline = Outline()
    /// The cards' lane: the whole width, or right of the side pane.
    private let lane = UILayoutGuide()
    private var narrowLayout: [NSLayoutConstraint] = []
    private var wideLayout: [NSLayoutConstraint] = []
    private var wide = false
    /// As the page's own two panes: narrower, each pane would be narrower than a phone.
    private static let wideFrom: CGFloat = 760

    private var header: SessionHeader?
    /// A view a slot, in order: a SlotCard, or a RemovedCard for one out for today.
    private var slotViews: [UIView] = []
    private var cards: [SlotCard] { slotViews.compactMap { $0 as? SlotCard } }
    private var notes: NotesPanel?
    private var football: FootballPanel?
    private var ownHeader: OwnHeader?
    private var ownTime: OwnTimeCard?
    private let addButton = UIButton(type: .custom)
    private let startOver = UIButton(type: .custom)
    /// An exercise was just added: scroll to it once it's drawn.
    private var revealNew = false
    /// What the content is built for: the session and its boxes. A change rebuilds it.
    private var shape = ""
    private var lastData: Data?
    private var reading = false
    private var readAgain = false
    private var toastSeen: Int?

    private lazy var keys: UIToolbar = {
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        // Strong's keypad has − and + beside Next: a step down or up from what's in the box.
        let less = UIBarButtonItem(image: UIImage(systemName: "minus"), primaryAction: UIAction { [weak self] _ in self?.step(-1) })
        let more = UIBarButtonItem(image: UIImage(systemName: "plus"), primaryAction: UIAction { [weak self] _ in self?.step(1) })
        less.accessibilityLabel = "Step down"
        more.accessibilityLabel = "Step up"
        bar.items = [
            UIBarButtonItem(title: "Next", primaryAction: UIAction { [weak self] _ in self?.nextField() }),
            .flexibleSpace(),
            less,
            .fixedSpace(24),
            more,
            .flexibleSpace(),
            UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.view.endEditing(true) }),
        ]
        bar.tintColor = Style.accent
        bar.sizeToFit()
        return bar
    }()

    init(page: Page) {
        self.page = page
        super.init(pageView: "train")
    }

    required init?(coder: NSCoder) { return nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        overlay.backgroundColor = Style.ground
        overlay.isHidden = true
        view.addSubview(overlay)
        overlay.pin(to: view)

        scroll.alwaysBounceVertical = true
        scroll.keyboardDismissMode = .interactive
        scroll.contentInsetAdjustmentBehavior = .automatic
        scroll.refreshControl = refresher
        refresher.addAction(UIAction { [weak self] _ in self?.pulled() }, for: .valueChanged)
        overlay.addSubview(bar)
        overlay.addSubview(scroll)
        scroll.addSubview(content)
        side.alwaysBounceVertical = true
        side.keyboardDismissMode = .interactive
        side.contentInsetAdjustmentBehavior = .automatic
        side.isHidden = true
        sideRule.backgroundColor = Style.rule
        sideRule.isHidden = true
        overlay.addSubview(side)
        overlay.addSubview(sideRule)
        side.addSubview(sideContent)
        overlay.addLayoutGuide(lane)
        for v in [bar, scroll, content, side, sideContent, sideRule] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false }

        overlay.keyboardLayoutGuide.usesBottomSafeArea = false
        let guide = overlay.safeAreaLayoutGuide
        let fullWidth = content.widthAnchor.constraint(equalTo: lane.widthAnchor, constant: -32)
        fullWidth.priority = .defaultHigh
        let sideShare = side.widthAnchor.constraint(equalTo: guide.widthAnchor, multiplier: 0.38)
        sideShare.priority = .defaultHigh
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: guide.topAnchor),
            bar.leadingAnchor.constraint(equalTo: overlay.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: overlay.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: bar.bottomAnchor),
            scroll.trailingAnchor.constraint(equalTo: overlay.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: overlay.keyboardLayoutGuide.topAnchor),
            scroll.contentLayoutGuide.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            lane.topAnchor.constraint(equalTo: bar.bottomAnchor),
            lane.bottomAnchor.constraint(equalTo: overlay.bottomAnchor),
            lane.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 18),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -28),
            content.centerXAnchor.constraint(equalTo: lane.centerXAnchor),
            content.widthAnchor.constraint(lessThanOrEqualToConstant: 720),
            content.leadingAnchor.constraint(greaterThanOrEqualTo: lane.leadingAnchor, constant: 16),
            fullWidth,
            // The side pane, shown only on a wide screen.
            side.topAnchor.constraint(equalTo: bar.bottomAnchor),
            side.bottomAnchor.constraint(equalTo: overlay.keyboardLayoutGuide.topAnchor),
            side.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            side.widthAnchor.constraint(lessThanOrEqualToConstant: 420),
            side.widthAnchor.constraint(greaterThanOrEqualToConstant: 290),
            sideShare,
            side.contentLayoutGuide.widthAnchor.constraint(equalTo: side.frameLayoutGuide.widthAnchor),
            sideContent.topAnchor.constraint(equalTo: side.contentLayoutGuide.topAnchor, constant: 18),
            sideContent.bottomAnchor.constraint(equalTo: side.contentLayoutGuide.bottomAnchor, constant: -28),
            sideContent.leadingAnchor.constraint(equalTo: side.frameLayoutGuide.leadingAnchor, constant: 16),
            sideContent.trailingAnchor.constraint(equalTo: side.frameLayoutGuide.trailingAnchor, constant: -16),
            sideRule.topAnchor.constraint(equalTo: bar.bottomAnchor),
            sideRule.bottomAnchor.constraint(equalTo: overlay.bottomAnchor),
            sideRule.leadingAnchor.constraint(equalTo: side.trailingAnchor),
            sideRule.widthAnchor.constraint(equalToConstant: 0.5),
        ])
        narrowLayout = [
            scroll.leadingAnchor.constraint(equalTo: overlay.leadingAnchor),
            lane.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
        ]
        wideLayout = [
            scroll.leadingAnchor.constraint(equalTo: side.trailingAnchor),
            lane.leadingAnchor.constraint(equalTo: side.trailingAnchor),
        ]
        NSLayoutConstraint.activate(narrowLayout)
        outline.onPick = { [weak self] n in self?.scrollTo(n) }

        bar.picked = { [weak self] id in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.view.endEditing(true)
            self?.act(["op": "pick", "id": id])
        }

        saveButton.layer.cornerRadius = 12
        saveButton.layer.cornerCurve = .continuous
        saveButton.heightAnchor.constraint(equalToConstant: 54).isActive = true
        saveButton.addAction(UIAction { [weak self] _ in
            self?.view.endEditing(true)
            self?.act(["op": "save"])
        }, for: .touchUpInside)

        // Add an exercise (the picker), a session's for today or the own workout's, and the
        // own workout's start over (Strong's Add Exercises and Cancel Workout).
        addButton.backgroundColor = Style.accentSoft
        addButton.layer.cornerRadius = 12
        addButton.layer.cornerCurve = .continuous
        addButton.setAttributedTitle(Style.caps("+ Add exercise", Style.mono(13, .semibold), Style.accent), for: .normal)
        addButton.heightAnchor.constraint(equalToConstant: 48).isActive = true
        addButton.addAction(UIAction { [weak self] _ in
            self?.pickExercise(title: "Add exercise") { name in
                self?.revealNew = true
                self?.act(["op": "add", "name": name])
            }
        }, for: .touchUpInside)
        startOver.backgroundColor = Style.red.withAlphaComponent(0.12)
        startOver.layer.cornerRadius = 12
        startOver.layer.cornerCurve = .continuous
        startOver.setAttributedTitle(Style.caps("Start over", Style.mono(12, .semibold), Style.red), for: .normal)
        startOver.heightAnchor.constraint(equalToConstant: 44).isActive = true
        startOver.addAction(UIAction { [weak self] _ in self?.confirmStartOver() }, for: .touchUpInside)

        debrief.onDismiss = { [weak self] in self?.act(["op": "dismiss"]) }
        debrief.onWatch = { [weak self] in self?.act(["op": "watch"]) }
        debrief.onNow = { [weak self] in self?.act(["op": "debrief"]) }
        debrief.onAsk = { [weak self] text in self?.act(["op": "ask", "text": text]) }
        debrief.ask.addAction(UIAction { [weak self] _ in
            if let field = self?.debrief.ask { self?.reveal(field) }
        }, for: .editingDidBegin)
        status.textAlignment = .center

        toastLabel.numberOfLines = 0
        toastLabel.textAlignment = .center
        toastLabel.font = Style.body(14, .medium)
        toastLabel.layer.cornerRadius = 18
        toastLabel.layer.masksToBounds = true
        toastLabel.alpha = 0
        overlay.addSubview(toastLabel)
        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        let toastBottom = toastLabel.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -12)
        self.toastBottom = toastBottom
        NSLayoutConstraint.activate([
            toastLabel.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            toastBottom,
            toastLabel.widthAnchor.constraint(lessThanOrEqualTo: guide.widthAnchor, constant: -48),
            toastLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),
        ])

        // The rest timer floats over the bottom of the list, and over the keyboard while a
        // set is being typed.
        overlay.addSubview(restBar)
        restBar.translatesAutoresizingMaskIntoConstraints = false
        let restWide = restBar.widthAnchor.constraint(equalTo: guide.widthAnchor, constant: -20)
        restWide.priority = .defaultHigh
        let restLow = restBar.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -10)
        restLow.priority = .defaultHigh
        NSLayoutConstraint.activate([
            restBar.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            restBar.widthAnchor.constraint(lessThanOrEqualToConstant: 620),
            restWide,
            restLow,
            restBar.bottomAnchor.constraint(lessThanOrEqualTo: guide.bottomAnchor, constant: -10),
            restBar.bottomAnchor.constraint(lessThanOrEqualTo: overlay.keyboardLayoutGuide.topAnchor, constant: -8),
        ])
        restBar.onAdd = { [weak self] d in self?.act(["op": "rest.add", "delta": d]) }
        restBar.onSkip = { [weak self] in self?.act(["op": "rest.skip"]) }
        restBar.shownChanged = { [weak self] on in self?.makeRoom(on) }
    }

    /// The rest bar came or went: the list scrolls clear of it, and a toast sits above it.
    private func makeRoom(_ on: Bool) {
        view.layoutIfNeeded()
        let h = on ? restBar.bounds.height + 20 : 0
        scroll.contentInset.bottom = h
        scroll.verticalScrollIndicatorInsets.bottom = h
        toastBottom?.constant = on ? -(restBar.bounds.height + 22) : -12
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        place()
    }

    /// One pane or two, by the width, and the header where it belongs: atop the cards, or
    /// atop the side pane with the outline under it. Football is one panel: one pane.
    private func place() {
        let width = view.bounds.width - view.safeAreaInsets.left - view.safeAreaInsets.right
        let lead: UIView?
        if let h = header { lead = h } else { lead = ownHeader }
        let on = width >= TrainScreen.wideFrom && lead != nil
        if on != wide {
            wide = on
            NSLayoutConstraint.deactivate(on ? narrowLayout : wideLayout)
            NSLayoutConstraint.activate(on ? wideLayout : narrowLayout)
            side.isHidden = !on
            sideRule.isHidden = !on
        }
        header?.side = on
        guard let lead else { return }
        if on, lead.superview !== sideContent {
            sideContent.insertArrangedSubview(lead, at: 0)
            sideContent.addArrangedSubview(outline)
        } else if !on, lead.superview !== content {
            outline.removeFromSuperview()
            content.insertArrangedSubview(lead, at: 0)
            content.setCustomSpacing(18, after: lead)
        }
    }

    /// The outline's tap: the cards scroll to that slot's.
    private func scrollTo(_ n: Int) {
        guard slotViews.indices.contains(n) else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        view.layoutIfNeeded()
        let card = slotViews[n]
        let y = card.convert(card.bounds, to: scroll).minY - 12
        let top = -scroll.adjustedContentInset.top
        let bottom = max(top, scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom)
        scroll.setContentOffset(CGPoint(x: 0, y: max(top, min(y, bottom))), animated: true)
    }

    // The web view comes and goes under this screen; this screen stays on top of it.
    @discardableResult
    override func hold(_ web: WKWebView) -> Int {
        let arrival = super.hold(web)
        view.bringSubviewToFront(overlay)
        return arrival
    }

    override func leaveSnapshot(of web: WKWebView) {
        super.leaveSnapshot(of: web)
        view.bringSubviewToFront(overlay)
    }

    // MARK: Reading and acting

    /// Reads the page's state again. Called when the page says something changed.
    func refresh() {
        guard isViewLoaded else { return }
        if reading {
            readAgain = true
            return
        }
        reading = true
        Task {
            let data = await page.trainState()
            reading = false
            if let data { apply(data) } else { show(false) }
            if readAgain {
                readAgain = false
                refresh()
            }
        }
    }

    /// A session or the own workout, from outside the screen (the title bar's +).
    func pick(_ id: String) {
        view.endEditing(true)
        act(["op": "pick", "id": id])
    }

    private func act(_ action: [String: Any]) {
        Task {
            if let data = await page.trainAct(action) { apply(data) }
        }
    }

    private func pulled() {
        act(["op": "refresh"])
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            refresher.endRefreshing()
        }
    }

    private func show(_ on: Bool) {
        guard overlay.isHidden == on else { return }
        overlay.isHidden = !on
        if on { view.bringSubviewToFront(overlay) } else { view.endEditing(true) }
    }

    private func apply(_ data: Data) {
        guard data != lastData else { return }
        lastData = data
        // A state this build can't read: the page's own Train shows instead of a stale one.
        guard let st = try? JSONDecoder().decode(TrainState.self, from: data) else { return show(false) }
        // Set rows came with version 3; an older page (an offline copy) draws its own.
        let native = (st.native ?? false) && (st.v ?? 0) >= 3
        show(native && !(st.modal ?? false))
        guard native else { return }

        // The own workout isn't in the bar (build 21): it starts from the title bar's +.
        bar.update((st.tabs ?? []).filter { $0.id != "own" }, current: st.cur ?? "")
        let next = shapeOf(st)
        bar.setProgress(progress(st), animated: next.split(separator: "|").first == shape.split(separator: "|").first)
        restBar.update(st.rest)
        RestAlarm.set(st.rest)
        RestLive.set(st.rest)
        if next != shape {
            let sameSession = next.split(separator: "|").first == shape.split(separator: "|").first
            let y = scroll.contentOffset.y
            rebuild(st)
            shape = next
            fill(st, quiet: true)
            view.layoutIfNeeded()
            let top = -scroll.adjustedContentInset.top
            if sameSession {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                scroll.contentOffset.y = max(top, min(y, bottom))
            } else {
                scroll.contentOffset.y = top
            }
        } else {
            fill(st, quiet: false)
        }
        if revealNew, let card = slotViews.last {
            revealNew = false
            view.layoutIfNeeded()
            scroll.scrollRectToVisible(card.convert(card.bounds, to: scroll).insetBy(dx: 0, dy: -16), animated: true)
        }
        showToast(st.toast)
    }

    /// Sets ticked of today's, for the bar under the sessions; none for football.
    private func progress(_ st: TrainState) -> CGFloat? {
        guard st.football == nil else { return nil }
        let (done, of) = st.own.map { ($0.logged, $0.of) } ?? (st.session?.logged, st.session?.of)
        guard let total = Double(of ?? ""), total > 0 else { return 0 }
        return CGFloat((Double(done ?? "") ?? 0) / total)
    }

    /// The slots and their set rows: a set added, a slot out or back, an exercise added.
    private func shapeOf(_ st: TrainState) -> String {
        if st.football != nil { return (st.cur ?? "") + "|football" }
        // A superset made or left changes where its cards sit and how close (build 26).
        let key: (TrainSlot) -> String = { x in
            "\(x.i ?? -1)" + (x.removed == true ? "x" : ":\(x.sets?.count ?? 0)") + (x.superset?.pos ?? "")
        }
        if let o = st.own { return "own|" + (o.exercises ?? []).map(key).joined(separator: ",") }
        return (st.cur ?? "") + "|" + (st.session?.exercises ?? []).map(key).joined(separator: ",")
    }

    // MARK: Drawing

    private func rebuild(_ st: TrainState) {
        content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        sideContent.arrangedSubviews.forEach { $0.removeFromSuperview() }
        header = nil
        slotViews = []
        notes = nil
        football = nil
        ownHeader = nil
        ownTime = nil
        if st.football != nil {
            let p = FootballPanel()
            p.onPlayed = { [weak self] v in self?.act(["op": "played", "value": v]) }
            p.onEffort = { [weak self] v in self?.act(["op": "effort", "value": v]) }
            p.onNotes = { [weak self] v in self?.act(["op": "notes", "value": v]) }
            p.onWatch = { [weak self] in self?.act(["op": "watch"]) }
            p.notes.onFocus = { [weak self] box in self?.reveal(box) }
            content.addArrangedSubview(p)
            football = p
        } else if let o = st.own {
            let h = OwnHeader()
            h.onName = { [weak self] v in self?.act(["op": "own.name", "value": v]) }
            h.onPreset = { [weak self] p in
                UISelectionFeedbackGenerator().selectionChanged()
                self?.view.endEditing(true)
                self?.act(["op": "own.preset", "value": p])
            }
            h.onFocus = { [weak self] box in self?.reveal(box) }
            content.addArrangedSubview(h)
            ownHeader = h
            for (n, x) in (o.exercises ?? []).enumerated() {
                let v = slotView(x, n: n)
                content.addArrangedSubview(v)
                slotViews.append(v)
            }
            joinSupersets(o.exercises ?? [])
            content.addArrangedSubview(addButton)
            let t = OwnTimeCard(keys: keys)
            t.onMinutes = { [weak self] v in self?.act(["op": "own.minutes", "value": v]) }
            t.onEffort = { [weak self] v in self?.act(["op": "effort", "value": v]) }
            t.onFocus = { [weak self] box in self?.reveal(box) }
            content.addArrangedSubview(t)
            ownTime = t
            let n = NotesPanel(caption: "Saved with the workout", withExtra: false)
            n.onNotes = { [weak self] v in self?.act(["op": "notes", "value": v]) }
            n.onFocus = { [weak self] box in self?.reveal(box) }
            content.addArrangedSubview(n)
            notes = n
            content.setCustomSpacing(18, after: h)
            content.setCustomSpacing(22, after: addButton)
        } else if let s = st.session {
            let h = SessionHeader()
            h.toggleShort = { [weak self] in self?.act(["op": "short"]) }
            h.ready.onUpdate = { [weak self] in self?.act(["op": "watch"]) }
            content.addArrangedSubview(h)
            header = h
            for (n, x) in (s.exercises ?? []).enumerated() {
                let v = slotView(x, n: n)
                content.addArrangedSubview(v)
                slotViews.append(v)
            }
            joinSupersets(s.exercises ?? [])
            content.addArrangedSubview(addButton)
            content.setCustomSpacing(22, after: addButton)
            let n = NotesPanel()
            n.onNotes = { [weak self] v in self?.act(["op": "notes", "value": v]) }
            n.onExtra = { [weak self] v in self?.act(["op": "extra", "value": v]) }
            n.onFocus = { [weak self] box in self?.reveal(box) }
            content.addArrangedSubview(n)
            notes = n
            content.setCustomSpacing(18, after: h)
        }
        content.addArrangedSubview(saveButton)
        content.addArrangedSubview(debrief)
        content.addArrangedSubview(status)
        if let last = content.arrangedSubviews.dropLast(3).last { content.setCustomSpacing(20, after: last) }
        if st.own != nil {
            content.addArrangedSubview(startOver)
            content.setCustomSpacing(28, after: status)
        }
        place()
    }

    /// A superset's cards sit close together (build 26), as on the page.
    private func joinSupersets(_ xs: [TrainSlot]) {
        for (v, x) in zip(slotViews, xs) {
            let pos = x.superset?.pos ?? ""
            if pos == "first" || pos == "mid" { content.setCustomSpacing(4, after: v) }
        }
    }

    /// Everything that changes without changing the shape: text, typed values, states.
    private func fill(_ st: TrainState, quiet: Bool) {
        if let fb = st.football { football?.update(fb) }
        if let s = st.session {
            header?.update(s)
            fillSlots(s.exercises ?? [], quiet: quiet)
            outline.update(s.exercises ?? [])
            notes?.update(notes: s.notes ?? "", extra: s.extra ?? "")
        }
        if let o = st.own {
            ownHeader?.update(o)
            fillSlots(o.exercises ?? [], quiet: quiet)
            outline.update(o.exercises ?? [])
            ownTime?.update(o)
            notes?.update(notes: o.notes ?? "", extra: "")
            startOver.isHidden = !(o.clear ?? false)
        }
        drawSave(st.save)
        debrief.update(st.debrief)
        status.text = st.status
        status.isHidden = (st.status ?? "").isEmpty
    }

    /// Each slot's view from its state; a slot whose last set was just ticked gives a tap.
    private func fillSlots(_ xs: [TrainSlot], quiet: Bool) {
        for (v, x) in zip(slotViews, xs) {
            if let card = v as? SlotCard {
                let was = card.done
                card.update(x, animated: !quiet)
                if !quiet, card.done, !was { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
            } else if let r = v as? RemovedCard {
                r.update(x)
            }
        }
    }

    /// A slot's view, wired to the page: a set's kg, reps and tick; sets; swap; out and back.
    private func slotView(_ x: TrainSlot, n: Int) -> UIView {
        let i = x.i ?? n
        if x.removed == true {
            let r = RemovedCard()
            r.onRestore = { [weak self] in self?.act(["op": "restore", "i": i]) }
            return r
        }
        let card = SlotCard(sets: x.sets?.count ?? 0, keys: keys)
        card.onKg = { [weak self] set, v in self?.act(["op": "kg", "i": i, "set": set, "value": v]) }
        card.onRep = { [weak self] set, v in self?.act(["op": "rep", "i": i, "set": set, "value": v]) }
        card.onTick = { [weak self] set in self?.act(["op": "tick", "i": i, "set": set]) }
        card.onPrev = { [weak self] set in self?.act(["op": "prev", "i": i, "set": set]) }
        card.onDelete = { [weak self] set in self?.act(["op": "delset", "i": i, "set": set]) }
        card.onSets = { [weak self] d in self?.act(["op": "sets", "i": i, "delta": d]) }
        card.onKind = { [weak self, weak card] in self?.openSheet(i, card: card) }
        card.onFold = { [weak self] in self?.act(["op": "fold", "i": i]) }
        card.onUnfold = { [weak self] in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.act(["op": "unfold", "i": i])
        }
        card.onFocus = { [weak self] box in self?.reveal(box) }
        return card
    }

    private func drawSave(_ save: TrainSave?) {
        let look = save?.look ?? ""
        saveButton.isEnabled = save?.enabled ?? true
        let bg: UIColor = look == "saving" ? Style.surface2 : look == "error" ? Style.red : Style.accent
        let fg: UIColor = look == "saving" ? Style.ink2 : look == "error" ? .white : Style.accentInk
        saveButton.backgroundColor = bg
        saveButton.setAttributedTitle(NSAttributedString(string: (save?.text ?? "Save").uppercased(), attributes: [
            .font: Style.display(20), .foregroundColor: fg, .kern: 1.6]), for: .normal)
        saveButton.alpha = saveButton.isEnabled || look == "saving" ? 1 : 0.6
    }

    private func showToast(_ t: TrainToast?) {
        guard let t, let id = t.id else { return }
        guard toastSeen != nil else { toastSeen = id; return }   // the page's last toast, from before
        guard id != toastSeen else { return }
        toastSeen = id
        guard view.window != nil, !overlay.isHidden else { return }
        let bad = t.kind == "err"
        UINotificationFeedbackGenerator().notificationOccurred(bad ? .error : .success)
        toastLabel.backgroundColor = bad ? Style.red : Style.ink
        toastLabel.textColor = bad ? .white : Style.ground
        toastLabel.text = "   " + (t.text ?? "") + "   "
        overlay.bringSubviewToFront(toastLabel)
        UIView.animate(withDuration: 0.2) { self.toastLabel.alpha = 1 }
        Task {
            try? await Task.sleep(for: .seconds(3))
            guard toastSeen == id else { return }
            UIView.animate(withDuration: 0.3) { self.toastLabel.alpha = 0 }
        }
    }

    // MARK: Typing

    /// The boxes in order down the screen, for the keyboard's Next.
    private var fields: [UITextField] {
        cards.filter { !$0.isHidden && !$0.folded }.flatMap { $0.fields } + (ownTime.map { [$0.minutes.field] } ?? [])
    }

    /// − and + on the keyboard's bar: reps by one, kilograms by 2.5, minutes by five. An
    /// empty box steps from its grey number, else starts at one step.
    private func step(_ dir: Double) {
        guard let f = fields.first(where: { $0.isFirstResponder }) else { return }
        let size: Double = f.keyboardType == .decimalPad ? 2.5 : f === ownTime?.minutes.field ? 5 : 1
        var v: Double
        if let n = Double((f.text ?? "").replacingOccurrences(of: ",", with: ".")) {
            v = n + dir * size
        } else {
            let hint = f.attributedPlaceholder?.string ?? f.placeholder ?? ""
            let lead = String(hint.prefix(while: { $0.isNumber || $0 == "." }))
            if let base = Double(lead) { v = base + dir * size } else { v = dir > 0 ? size : 0 }
        }
        v = max(0, v)
        f.text = v == v.rounded() ? String(Int(v)) : String(v)
        f.sendActions(for: .editingChanged)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func nextField() {
        let all = fields
        guard let i = all.firstIndex(where: { $0.isFirstResponder }), i + 1 < all.count else {
            view.endEditing(true)
            return
        }
        all[i + 1].becomeFirstResponder()
    }

    // MARK: The own workout and the picker

    /// Out for today, or out of the own workout; asks first, as Strong does, once a set in
    /// it is ticked.
    private func remove(_ i: Int, card: SlotCard?) {
        guard let card, card.ticked else {
            act(["op": "remove", "i": i])
            return
        }
        view.endEditing(true)
        let name = card.exerciseName.isEmpty ? "it" : card.exerciseName
        let alert = UIAlertController(title: "Take \(name) out?",
                                      message: "Its ticked sets go with it.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Take out", style: .destructive) { [weak self] _ in
            self?.act(["op": "remove", "i": i])
        })
        present(alert, animated: true)
    }

    private func confirmStartOver() {
        view.endEditing(true)
        let alert = UIAlertController(title: "Start over?",
                                      message: "This clears the name, the exercises, the time, the effort and the notes.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Start over", style: .destructive) { [weak self] _ in
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            self?.act(["op": "own.clear"])
        })
        present(alert, animated: true)
    }

    /// The exercise's sheet (SlotSheet.swift): its swaps, any exercise, its superset, out for
    /// today. A partner picked joins this one's superset, or leaves it if in it already.
    private func openSheet(_ i: Int, card: SlotCard?) {
        guard presentedViewController == nil, let slot = card?.slot else { return }
        view.endEditing(true)
        UISelectionFeedbackGenerator().selectionChanged()
        let sheet = SlotSheet(slot: slot, exercises: { [weak self] in await self?.exerciseList() ?? [] },
                              swap: { [weak self] name in self?.act(["op": "swap", "i": i, "name": name]) },
                              remove: { [weak self, weak card] in self?.remove(i, card: card) },
                              join: { [weak self] o in
                                  guard let j = o.i else { return }
                                  if o.on == true { self?.act(["op": "unsuperset", "i": j]) }
                                  else { self?.act(["op": "superset", "i": i, "with": j]) }
                              },
                              leave: { [weak self] in self?.act(["op": "unsuperset", "i": i]) })
        SlotSheet.present(sheet, from: self)
    }

    private func exerciseList() async -> [TrainExercise] {
        let data = await page.trainExercises()
        return data.flatMap { try? JSONDecoder().decode([TrainExercise].self, from: $0) } ?? []
    }

    /// Any exercise: the picker (ExercisePicker.swift), with the page's list.
    private func pickExercise(title: String, then picked: @escaping (String) -> Void) {
        guard presentedViewController == nil else { return }
        view.endEditing(true)
        Task {
            let picker = ExercisePicker(title: title, exercises: await exerciseList(), picked: picked)
            let nav = UINavigationController(rootViewController: picker)
            nav.navigationBar.tintColor = Style.accent
            nav.modalPresentationStyle = .pageSheet
            nav.sheetPresentationController?.prefersGrabberVisible = true
            present(nav, animated: true)
        }
    }

    /// Scrolls the box being typed in clear of the keyboard, once the keyboard is up.
    private func reveal(_ box: UIView) {
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard box.window != nil else { return }
            let holder = box.isDescendant(of: side) ? side : scroll
            var r = box.convert(box.bounds, to: holder).insetBy(dx: 0, dy: -24)
            // Clear of the rest bar too, which rides on the keyboard.
            if restBar.showing { r.size.height += restBar.bounds.height + 12 }
            holder.scrollRectToVisible(r, animated: true)
        }
    }
}
