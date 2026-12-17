import ActivityKit
import UIKit
import UserNotifications

/// The rest timer on the app's Train (build 16): after a tick, the rest counting down, as
/// the page has it (`rest` in the state: its end, its length, and after what). −15 and +15
/// change this rest only, Skip ends it; the page keeps the end time, so the bar and the
/// page always agree. When it's up the bar goes green with a tap, and a notification says so
/// if the phone is locked or the app is away (asked for once, the first time a rest starts).
/// How long a rest is, or none, is set in Settings.
@MainActor
final class RestBar: UIView {
    var onAdd: (Int) -> Void = { _ in }
    var onSkip: () -> Void = {}
    /// The bar came or went: the screen makes room for it.
    var shownChanged: (Bool) -> Void = { _ in }
    private(set) var showing = false

    private let clock = Style.label(Style.mono(24, .semibold), Style.ground, lines: 1)
    private let label = Style.label(Style.body(13), Style.ground, lines: 1)
    private let fill = UIView()
    private var fillWidth: NSLayoutConstraint?
    private var buttons: [UIButton] = []
    private var rest: TrainRest?
    private var loop: Task<Void, Never>?
    private var buzzed = false
    private var isUp = false
    /// A rest closed here (tapped once up, or up for a while): not shown again.
    private var closedEnd: Double?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Style.ink
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.25
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: 6)
        isHidden = true
        alpha = 0

        clock.font = Style.mono(24, .semibold)
        label.alpha = 0.72
        label.lineBreakMode = .byTruncatingTail
        let text = Style.stack(.vertical, 0, [clock, label])
        text.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let less = RestBar.button("−15", "15 seconds less") { [weak self] in self?.onAdd(-15) }
        let more = RestBar.button("+15", "15 seconds more") { [weak self] in self?.onAdd(15) }
        let skip = RestBar.button("Skip", "Skip the rest") { [weak self] in self?.onSkip() }
        buttons = [less, more, skip]
        let row = Style.stack(.horizontal, 6, [text] + buttons)
        row.alignment = .center
        addSubview(row)
        row.pin(to: self, inset: UIEdgeInsets(top: 9, left: 16, bottom: 11, right: 9))

        // How much of it is left, along the bottom edge.
        let track = UIView()
        track.clipsToBounds = true
        track.layer.cornerRadius = 16
        track.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        track.isUserInteractionEnabled = false
        addSubview(track)
        track.pin(to: self)
        fill.backgroundColor = Style.accent
        track.addSubview(fill)
        fill.translatesAutoresizingMaskIntoConstraints = false
        let w = fill.widthAnchor.constraint(equalToConstant: 0)
        fillWidth = w
        NSLayoutConstraint.activate([
            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
            fill.heightAnchor.constraint(equalToConstant: 3),
            w,
        ])
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) { return nil }

    private static func button(_ title: String, _ label: String, _ action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .custom)
        b.backgroundColor = UIColor.gray.withAlphaComponent(0.28)
        b.layer.cornerRadius = 10
        b.layer.cornerCurve = .continuous
        b.setAttributedTitle(NSAttributedString(string: title, attributes: [
            .font: Style.mono(14, .semibold), .foregroundColor: Style.ground]), for: .normal)
        b.accessibilityLabel = label
        b.widthAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
        b.heightAnchor.constraint(equalToConstant: 40).isActive = true
        b.addAction(UIAction { _ in
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        }, for: .touchUpInside)
        return b
    }

    /// The page's rest: nil when there is none.
    func update(_ r: TrainRest?) {
        guard r != rest else { return }
        if r?.end != rest?.end { buzzed = false }
        rest = r
        if let end = r?.end, end != closedEnd { start() } else { stop() }
    }

    private func start() {
        show(true)
        tick()
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard let self else { return }
                self.tick()
            }
        }
    }

    private func stop() {
        loop?.cancel()
        loop = nil
        show(false)
    }

    private func tick() {
        guard let r = rest, let end = r.end else { return stop() }
        let left = (end - Date().timeIntervalSince1970 * 1000) / 1000
        if left < -8 {
            closedEnd = end
            return stop()
        }
        let up = left <= 0
        if up != isUp {
            isUp = up
            UIView.animate(withDuration: 0.25) {
                self.backgroundColor = up ? Style.accent : Style.ink
                self.buttons.forEach { $0.alpha = up ? 0 : 1 }
            }
            buttons.forEach { $0.isUserInteractionEnabled = !up }
        }
        let ink = up ? Style.accentInk : Style.ground
        clock.textColor = ink
        label.textColor = ink
        if up {
            clock.text = "Rest’s up"
            label.text = "Next set. Tap to close"
            fillWidth?.constant = 0
            if !buzzed {
                buzzed = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        } else {
            let s = Int(left.rounded(.up))
            clock.text = "\(s / 60):" + String(format: "%02d", s % 60)
            label.text = r.label
            let total = Double(max(1, r.secs ?? 1))
            fillWidth?.constant = bounds.width * CGFloat(min(1, left / total))
        }
        accessibilityLabel = (clock.text ?? "") + ", " + (label.text ?? "")
    }

    @objc private func tapped() {
        guard isUp, let end = rest?.end else { return }
        closedEnd = end
        stop()
        onSkip()
    }

    private func show(_ on: Bool) {
        guard on != showing else { return }
        showing = on
        if on {
            isHidden = false
            transform = CGAffineTransform(translationX: 0, y: 24)
        }
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0,
                       options: [.allowUserInteraction]) {
            self.alpha = on ? 1 : 0
            self.transform = on ? .identity : CGAffineTransform(translationX: 0, y: 24)
        } completion: { _ in
            if !self.showing { self.isHidden = true }
        }
        shownChanged(on)
    }
}

/// "Rest's up" with the phone locked: one notification, set for the rest's end, moved when
/// the rest changes and taken away when it's skipped. In the app, the bar says it instead.
@MainActor
enum RestAlarm {
    private static let id = "matchday.rest"
    private static var setFor: Double?
    private static var generation = 0

    static func set(_ r: TrainRest?) {
        let end = r?.end
        guard end != setFor else { return }
        setFor = end
        generation += 1
        let mine = generation
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
        guard let end, end / 1000 - Date().timeIntervalSince1970 > 2 else { return }
        let body = r?.label ?? ""
        Task {
            let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            let left = end / 1000 - Date().timeIntervalSince1970
            guard allowed, mine == generation, left > 1 else { return }
            let content = UNMutableNotificationContent()
            content.title = "Rest’s up"
            content.body = body.isEmpty ? "Next set." : body + ". Next set."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }
}

/// The rest on the Lock Screen and in the Dynamic Island (build 22): a Live Activity from
/// the tick to the end of the rest, drawn by the widget extension (Widgets/RestLive.swift).
/// It counts down by itself, so nothing needs to run while the app is away: once the rest
/// is over it says "Rest’s up" until the app is open again and the page lets the rest go,
/// or the next tick moves it on to the next rest. Off in Settings → Matchday → Live
/// Activities, or with the rest timer off.
@MainActor
enum RestLive {
    private static var shownEnd: Double?

    static func set(_ r: TrainRest?) {
        let end = r?.end
        guard end != shownEnd else { return }
        shownEnd = end
        guard let end, let secs = r?.secs, secs > 0 else { return stop() }
        let ends = Date(timeIntervalSince1970: end / 1000)
        guard ends.timeIntervalSinceNow > 1 else { return stop() }
        let state = RestAttributes.ContentState(starts: ends.addingTimeInterval(-Double(secs)), ends: ends,
                                                label: r?.label ?? "")
        let content = ActivityContent(state: state, staleDate: ends)
        let running = Activity<RestAttributes>.activities.filter { $0.activityState == .active }
        if let now = running.first {
            Task { await now.update(content) }
            for extra in running.dropFirst() { Task { await extra.end(nil, dismissalPolicy: .immediate) } }
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        _ = try? Activity.request(attributes: RestAttributes(), content: content, pushType: nil)
    }

    /// Every one of them, a leftover from before a relaunch too.
    static func stop() {
        for a in Activity<RestAttributes>.activities {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
