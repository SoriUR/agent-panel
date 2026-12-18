import AppKit
import CryptoKit
import IOKit.pwr_mgt
import ServiceManagement

// MARK: - pmset

enum PowerManagement {
    static let pmsetPath = "/usr/bin/pmset"

    /// nil when `pmset -g` could not be read or has no SleepDisabled line.
    static func isSleepDisabled() -> Bool? {
        guard let output = Shell.run(pmsetPath, ["-g"]).stdout else { return nil }
        return parseSleepDisabled(output)
    }

    static func parseSleepDisabled(_ output: String) -> Bool? {
        for line in output.split(separator: "\n") {
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard parts.count >= 2, parts[0] == "SleepDisabled" else { continue }
            return parts[1] == "1"
        }
        return nil
    }
}

// MARK: - Shell

enum Shell {
    struct RunResult {
        let status: Int32
        let stdout: String?
        let stderr: String?
    }

    static func run(_ path: String, _ arguments: [String]) -> RunResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        do {
            try process.run()
        } catch {
            return RunResult(status: -1, stdout: nil, stderr: error.localizedDescription)
        }
        let outData = out.fileHandleForReading.readDataToEndOfFile()
        let errData = err.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return RunResult(
            status: process.terminationStatus,
            stdout: String(data: outData, encoding: .utf8),
            stderr: String(data: errData, encoding: .utf8)
        )
    }
}

// MARK: - Idle sleep assertion

/// Same as `caffeinate -i`: system does not idle-sleep, display still may. Released automatically if the app dies.
enum IdleSleepAssertion {
    private static var id: IOPMAssertionID?

    static var isHeld: Bool { id != nil }

    static func set(_ hold: Bool) -> Bool {
        if hold {
            guard id == nil else { return true }
            var newID = IOPMAssertionID(0)
            let status = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Agent Panel: не засыпать" as CFString,
                &newID
            )
            guard status == kIOReturnSuccess else { return false }
            id = newID
        } else if let current = id {
            IOPMAssertionRelease(current)
            id = nil
        }
        return true
    }
}

// MARK: - Usage limits

/// Undocumented endpoints the Claude Code and Codex CLIs use themselves; tokens come from their local logins.
/// We never refresh tokens: refresh tokens rotate, and refreshing here would log the CLI out.
enum UsageLimits {
    struct Provider {
        let id: String
        let name: String
        /// Terminal command that logs the provider's CLI in.
        let login: String
        let fetch: () async -> Result<Usage, Failure>
    }

    // New providers go here; the menu lists them under "Список провайдеров" with checkmarks.
    static let providers = [
        // `claude` asks to /login when logged out and refreshes an expired token on start.
        Provider(id: "claude", name: "Claude", login: "claude", fetch: claude),
        Provider(id: "codex", name: "ChatGPT", login: "codex login", fetch: codex),
    ]

    struct Usage {
        let plan: String?
        let windows: [Window]
    }

    struct Window {
        let label: String
        let usedPercent: Double
        let resetsAt: Date?
    }

    enum Failure: Error {
        case notLoggedIn
        case tokenExpired
        /// 429: the endpoint wants us back no sooner than this.
        case rateLimited(until: Date)
        case other(String)
    }

    static func claude() async -> Result<Usage, Failure> {
        guard let raw = Shell.run("/usr/bin/security", ["find-generic-password", "-s", "Claude Code-credentials", "-w"]).stdout,
              let creds = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any],
              let oauth = creds["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String
        else { return .failure(.notLoggedIn) }

        var request = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        return await fetch(request).map { json in
            Usage(plan: oauth["subscriptionType"] as? String, windows: claudeWindows(json))
        }
    }

    /// Always "5 Hours", "Weekly", then per-model weeklies ("Weekly · Fable"), like claude.ai.
    /// `limits` is the newer shape; five_hour/seven_day are the older one and null while idle.
    private static func claudeWindows(_ json: [String: Any]) -> [Window] {
        var session: Window?
        var weekly: Window?
        var scoped: [Window] = []
        for limit in json["limits"] as? [[String: Any]] ?? [] {
            guard let percent = (limit["percent"] as? NSNumber)?.doubleValue else { continue }
            let group = limit["group"] as? String ?? ""
            let model = ((limit["scope"] as? [String: Any])?["model"] as? [String: Any])?["display_name"] as? String
            let resetsAt = parseISODate(limit["resets_at"] as? String)
            if group == "weekly" {
                if let model {
                    scoped.append(Window(label: "Weekly · \(model)", usedPercent: percent, resetsAt: resetsAt))
                } else {
                    weekly = Window(label: "Weekly", usedPercent: percent, resetsAt: resetsAt)
                }
            } else {
                session = Window(label: "5 Hours", usedPercent: percent, resetsAt: resetsAt)
            }
        }
        func legacy(_ key: String, _ label: String) -> Window? {
            guard let window = json[key] as? [String: Any],
                  let used = window["utilization"] as? Double else { return nil }
            return Window(label: label, usedPercent: used, resetsAt: parseISODate(window["resets_at"] as? String))
        }
        return [
            session ?? legacy("five_hour", "5 Hours") ?? Window(label: "5 Hours", usedPercent: 0, resetsAt: nil),
            weekly ?? legacy("seven_day", "Weekly"),
        ].compactMap { $0 } + scoped
    }

    static func codex() async -> Result<Usage, Failure> {
        let authURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/auth.json")
        guard let data = try? Data(contentsOf: authURL),
              let auth = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tokens = auth["tokens"] as? [String: Any],
              let token = tokens["access_token"] as? String
        else { return .failure(.notLoggedIn) }

        var request = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let account = tokens["account_id"] as? String {
            request.setValue(account, forHTTPHeaderField: "ChatGPT-Account-Id")
        }
        return await fetch(request).map { json in
            // Window lengths vary by plan (5h + week, or week only), so label by the length itself.
            let rateLimit = json["rate_limit"] as? [String: Any]
            let windows: [Window] = ["primary_window", "secondary_window"].compactMap { key in
                guard let window = rateLimit?[key] as? [String: Any],
                      let used = (window["used_percent"] as? NSNumber)?.doubleValue else { return nil }
                let seconds = (window["limit_window_seconds"] as? NSNumber)?.intValue ?? 0
                let resetsAt = (window["reset_at"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) }
                return Window(label: windowLabel(seconds: seconds), usedPercent: used, resetsAt: resetsAt)
            }
            return Usage(plan: json["plan_type"] as? String, windows: windows)
        }
    }

    private static func fetch(_ request: URLRequest) async -> Result<[String: Any], Failure> {
        var request = request
        request.timeoutInterval = 15
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 401 { return .failure(.tokenExpired) }
            if status == 429 {
                let http = response as? HTTPURLResponse
                let seconds = (http?.value(forHTTPHeaderField: "Retry-After")).flatMap(TimeInterval.init) ?? 300
                return .failure(.rateLimited(until: Date().addingTimeInterval(max(seconds, 60))))
            }
            guard status == 200, let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return .failure(.other("HTTP \(status)"))
            }
            return .success(json)
        } catch {
            return .failure(.other(error.localizedDescription))
        }
    }

    private static func windowLabel(seconds: Int) -> String {
        switch seconds {
        case 604_800: return "Weekly"
        case 86_400: return "Daily"
        case let s where s > 0 && s % 3600 == 0: return "\(s / 3600) Hours"
        default: return "Window"
        }
    }

    private static func parseISODate(_ string: String?) -> Date? {
        guard let string else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: string) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: string.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression))
    }

    /// A limit bar, or a text line when there is nothing to draw. `login` is set when clicking the row should log in.
    struct Row {
        let title: String
        var window: Window? = nil
        var login: String? = nil
    }

    static func rows(_ result: Result<Usage, Failure>, login: String) -> [Row] {
        switch result {
        case .success(let usage) where usage.windows.isEmpty:
            return [Row(title: "лимитов нет в ответе")]
        case .success(let usage):
            return usage.windows.map { Row(title: $0.label, window: $0) }
        case .failure(.notLoggedIn):
            return [Row(title: "не залогинен — войти…", login: login)]
        case .failure(.tokenExpired):
            return [Row(title: "токен протух — войти…", login: login)]
        case .failure(.rateLimited(let until)):
            let minutes = max(1, Int((until.timeIntervalSinceNow / 60).rounded(.up)))
            return [Row(title: "сервер просит подождать, обновлю через \(minutes) мин")]
        case .failure(.other(let details)):
            return [Row(title: "ошибка: \(details)")]
        }
    }

    /// "17% · Resets 4d"
    static func detail(_ window: Window) -> String {
        let text = "\(Int(window.usedPercent.rounded()))%"
        guard let reset = window.resetsAt else { return text }
        let seconds = reset.timeIntervalSinceNow
        guard seconds > 0 else { return text }
        let left = seconds >= 86_400 ? "\(Int(seconds / 86_400))d"
            : seconds >= 3600 ? "\(Int(seconds / 3600))h"
            : "\(max(1, Int(seconds / 60)))m"
        return text + " · Resets " + left
    }
}

// MARK: - LimitsCache

/// What the menu shows for one provider, and when to ask again. All three policies live here:
/// throttling, 429's «come back later», and keeping the last good numbers through a 429.
struct LimitsCache {
    /// Menu opens reuse the last answer instead of hammering the endpoint.
    static let minInterval: TimeInterval = 60

    var rows: [UsageLimits.Row]? = nil
    var plan: String? = nil
    var nextFetch: Date = .distantPast
    var hasData = false

    func shouldFetch(_ now: Date) -> Bool { now >= nextFetch }

    func started(_ now: Date) -> LimitsCache {
        var next = self
        next.nextFetch = now.addingTimeInterval(Self.minInterval)
        return next
    }

    func apply(_ result: Result<UsageLimits.Usage, UsageLimits.Failure>, login: String) -> LimitsCache {
        var next = self
        switch result {
        case .success(let usage):
            next.plan = usage.plan
            next.hasData = true
        case .failure(.rateLimited(let until)):
            next.nextFetch = until
            // Keep showing the last good numbers; they are at most a few minutes old.
            if hasData { return next }
        case .failure:
            next.hasData = false
        }
        next.rows = UsageLimits.rows(result, login: login)
        return next
    }
}

/// Menu row like claude.ai's: "Weekly      2% · Resets 4d" with a bar underneath.
final class LimitRowView: NSView {
    private let limit: UsageLimits.Window

    init(_ limit: UsageLimits.Window) {
        self.limit = limit
        super.init(frame: NSRect(x: 0, y: 0, width: 300, height: 30))
        // Menus size item views to the widest item; stretch with them.
        autoresizingMask = .width

        let title = NSTextField(labelWithString: limit.label)
        title.font = .menuFont(ofSize: 13)
        let detail = NSTextField(labelWithString: UsageLimits.detail(limit))
        detail.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        detail.textColor = .secondaryLabelColor
        detail.alignment = .right
        for label in [title, detail] {
            label.translatesAutoresizingMaskIntoConstraints = false
            addSubview(label)
        }
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.leadingInset),
            title.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            detail.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.trailingInset),
            detail.firstBaselineAnchor.constraint(equalTo: title.firstBaselineAnchor),
            detail.leadingAnchor.constraint(greaterThanOrEqualTo: title.trailingAnchor, constant: 12),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    // Leading matches regular menu item text (after the checkmark column).
    private static let leadingInset: CGFloat = 23
    private static let trailingInset: CGFloat = 14

    override func draw(_ dirtyRect: NSRect) {
        let track = NSRect(x: Self.leadingInset, y: 5, width: bounds.width - Self.leadingInset - Self.trailingInset, height: 4)
        NSColor.quaternaryLabelColor.setFill()
        NSBezierPath(roundedRect: track, xRadius: 2, yRadius: 2).fill()

        let share = min(max(limit.usedPercent / 100, 0), 1)
        let fillColor: NSColor = share >= 0.9 ? .systemRed : share >= 0.7 ? .systemOrange : .systemBlue
        fillColor.setFill()
        // Keep a dot visible at 0% so the bar reads as a bar.
        var fill = track
        fill.size.width = max(track.height, track.width * share)
        NSBezierPath(roundedRect: fill, xRadius: 2, yRadius: 2).fill()
    }
}

// MARK: - Agent activity

/// Busy agent sessions, from markers written by `agent-panel-agent-hook` (Claude Code / Codex hooks).
/// The marker contract (names, fields, what counts as alive) is the comment at the top of agent-hook.sh.
enum AgentActivity {
    static let markersDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".local/state/agent-panel/busy")
    /// Ctrl+C doesn't fire Stop, so a marker whose transcript went quiet this long counts as finished.
    /// Generous: a false "finished" here powers the Mac off mid-work.
    static let staleAfter: TimeInterval = 30 * 60

    struct Session {
        let id: String
        let agent: String
        /// Live subagents of this session (markers `<session>.<agent_id>`).
        var subagents = 0
    }

    /// A session is busy while its turn marker or any of its subagent markers is alive. Removes markers of dead processes.
    static func busySessions(in dir: URL = markersDir, now: Date) -> [Session] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: dir.path) else { return [] }
        var result: [Session] = []
        for name in names.sorted() where !name.hasPrefix(".") {
            let url = dir.appendingPathComponent(name)
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            var fields: [String: String] = [:]
            for line in text.split(separator: "\n") {
                let pair = line.split(separator: "=", maxSplits: 1).map(String.init)
                if pair.count == 2 { fields[pair[0]] = pair[1] }
            }
            guard let pid = fields["pid"].flatMap({ Int32($0) }), kill(pid, 0) == 0 else {
                try? fm.removeItem(at: url) // agent process is gone
                continue
            }
            let markerDate = modified(url.path) ?? .distantPast
            let transcriptDate = fields["transcript"].flatMap(modified) ?? .distantPast
            guard now.timeIntervalSince(max(markerDate, transcriptDate)) < staleAfter else { continue }
            let parts = name.split(separator: ".", maxSplits: 1)
            let id = String(parts[0])
            let isSubagent = parts.count == 2
            if let index = result.firstIndex(where: { $0.id == id }) {
                if isSubagent { result[index].subagents += 1 }
            } else {
                result.append(Session(id: id, agent: fields["agent"] ?? "?", subagents: isSubagent ? 1 : 0))
            }
        }
        return result
    }

    /// "Claude 2 (субагентов 3), Codex 1"
    static func summary(_ sessions: [Session]) -> String {
        let names = ["claude": "Claude", "codex": "Codex"]
        return Dictionary(grouping: sessions, by: \.agent)
            .sorted { $0.key < $1.key }
            .map { agent, list in
                let subagents = list.reduce(0) { $0 + $1.subagents }
                return "\(names[agent] ?? agent) \(list.count)" + (subagents > 0 ? " (субагентов \(subagents))" : "")
            }
            .joined(separator: ", ")
    }

    private static func modified(_ path: String) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date
    }
}

// MARK: - SleepOwner

/// Who wants `disablesleep` on. One rule: it is on exactly while the set of owners is not empty.
enum SleepOwner {
    enum Owner: String {
        /// The «Не засыпать при закрытой крышке» checkbox.
        case manual
        /// `AgentShutdown` holding sleep until the shutdown.
        case agents
    }

    /// Someone ran `pmset disablesleep` by hand: take the system's value as the truth. nil = unreadable, keep ours.
    static func adopt(_ owners: Set<Owner>, system: Bool?) -> Set<Owner> {
        guard let system else { return owners }
        if system && owners.isEmpty { return [.manual] }
        if !system && !owners.isEmpty { return [] }
        return owners
    }

    /// What to give `pmset`; nil = already right.
    static func command(_ owners: Set<Owner>, system: Bool) -> Bool? {
        let want = !owners.isEmpty
        return system == want ? nil : want
    }
}

// MARK: - AgentShutdown

/// «Выключить Mac, когда агенты закончат»: a pure state machine. The app feeds it events and runs the effects.
/// Never persisted: a stale «on» must not power the Mac off some other day.
///
///   off ──arm──► waiting ──busy──► busy ──quiet──► quiet(60 s, no window) ──► countdown(60 s, window) ──► shuttingDown
///                                   ▲                     │                        │                     │ forceAt
///                                   └──── busy again ─────┴────────────────────────┘                     ▼ shutdownForce
///   disarm / «Отмена» from anywhere ──► off (+ sleepIfLidClosed if sleep was held)
enum AgentShutdown {
    /// All agents quiet this long before the countdown window shows: a new turn may still be on its way.
    static let quietSeconds: TimeInterval = 60
    static let countdownSeconds: TimeInterval = 60
    /// Graceful shutdown gets this long before the forced one.
    static let forceAfter: TimeInterval = 60

    enum State: Equatable {
        case off
        /// Armed, no agent seen busy yet: shut down only after a busy → idle transition.
        case waiting
        case busy
        case quiet(until: Date)
        case countdown(deadline: Date)
        /// Graceful shutdown sent; `forceAt` nil once the forced one went out. Sleep stays held, no sleepnow.
        case shuttingDown(forceAt: Date?)

        /// disablesleep must be held for agents: a closed lid must not sleep before the shutdown.
        var holdsSleep: Bool {
            switch self {
            case .off, .waiting: return false
            case .busy, .quiet, .countdown, .shuttingDown: return true
            }
        }
    }

    enum Event {
        case arm
        /// Unchecked in the menu or «Отмена» in the countdown window.
        case disarm
        case tick(busy: Bool, now: Date)
    }

    enum Effect: Equatable {
        case shutdownGraceful
        case shutdownForce
        /// Sleep is no longer held for agents; with the lid closed the Mac would sit awake until some event.
        case sleepIfLidClosed
    }

    static func reduce(_ state: State, _ event: Event) -> (State, [Effect]) {
        switch (state, event) {
        case (.off, .arm):
            return (.waiting, [])
        case (_, .arm), (.off, .disarm), (.off, .tick):
            return (state, [])
        case (_, .disarm):
            return (.off, state.holdsSleep ? [.sleepIfLidClosed] : [])
        case (.shuttingDown(let forceAt), .tick(_, let now)):
            guard let forceAt, now >= forceAt else { return (state, []) }
            return (.shuttingDown(forceAt: nil), [.shutdownForce])
        case (_, .tick(busy: true, _)):
            return (.busy, [])
        case (.waiting, .tick(busy: false, _)):
            return (.waiting, [])
        case (.busy, .tick(busy: false, let now)):
            return (.quiet(until: now.addingTimeInterval(quietSeconds)), [])
        case (.quiet(let until), .tick(busy: false, let now)):
            guard now >= until else { return (state, []) }
            return (.countdown(deadline: now.addingTimeInterval(countdownSeconds)), [])
        case (.countdown(let deadline), .tick(busy: false, let now)):
            guard now >= deadline else { return (state, []) }
            return (.shuttingDown(forceAt: now.addingTimeInterval(forceAfter)), [.shutdownGraceful])
        }
    }
}

/// Closed lid with no external display: after releasing disablesleep the Mac may sit awake until some event.
enum Clamshell {
    static var isClosed: Bool {
        Shell.run("/usr/sbin/ioreg", ["-r", "-k", "AppleClamshellState", "-d", "1"]).stdout?
            .contains("\"AppleClamshellState\" = Yes") ?? false
    }

    static func sleepNow() {
        _ = Shell.run(PowerManagement.pmsetPath, ["sleepnow"])
    }
}

enum Shutdown {
    /// Like  → Shut Down, without the confirmation dialog; any app may still cancel it.
    static func graceful() {
        DispatchQueue.global().async {
            _ = Shell.run("/usr/bin/osascript", ["-e", "tell application \"loginwindow\" to «event aevtshut»"])
        }
    }
    // The forced one is `Root.run(.shutdownNow)`.
}

// MARK: - Agent hooks setup

/// Installs the hook script from the app bundle and wires it into Claude Code and Codex. Idempotent: run on every arm.
/// Only touches its own entries (backup first); entries from older versions stay valid, the arguments never change meaning.
/// Entries of the hook's LidAwake-era path are rewritten in place to the new path, so no group shifts and Codex trust
/// keys of other hooks stay where they are.
enum AgentSetup {
    private static let home = FileManager.default.homeDirectoryForCurrentUser
    static let hookPath = home.appendingPathComponent(".local/bin/agent-panel-agent-hook").path
    /// Before the rename to Agent Panel (2026-12): its hook, markers and settings entries get migrated here.
    private static let legacyHookPath = home.appendingPathComponent(".local/bin/lidawake-agent-hook").path
    private static let legacyStateDir = home.appendingPathComponent(".local/state/lidawake").path

    /// Event → hook argument; agent-hook.sh says what each argument does. Both agents document these events
    /// (code.claude.com/docs/en/hooks, learn.chatgpt.com/docs/hooks); Interrupt needs Claude Code 2.1.335+.
    private static let commonEvents = [
        "UserPromptSubmit": "busy", "Stop": "idle", "Interrupt": "idle", "SessionEnd": "idle",
        "SubagentStart": "subagent-start", "SubagentStop": "subagent-stop",
    ]

    static func run() throws {
        _ = try installHook()
        let claudeDir = home.appendingPathComponent(".claude")
        if FileManager.default.fileExists(atPath: claudeDir.path) {
            let events = commonEvents.merging(["StopFailure": "idle"]) { $1 }
            _ = try merge(into: claudeDir.appendingPathComponent("settings.json"), events: events)
        }
        let codexDir = home.appendingPathComponent(".codex")
        if FileManager.default.fileExists(atPath: codexDir.path) {
            let hooksFile = codexDir.appendingPathComponent("hooks.json")
            _ = try merge(into: hooksFile, events: commonEvents)
            _ = try trustCodexHooks(hooksFile, config: codexDir.appendingPathComponent("config.toml"))
        }
        // Settings no longer point at them; agent sessions started before this still do, until restarted.
        try? FileManager.default.removeItem(atPath: legacyHookPath)
        try? FileManager.default.removeItem(atPath: legacyStateDir)
    }

    // MARK: Codex hook trust

    /// Codex runs a hook only if config.toml has `[hooks.state."<file>:<event>:<group>:<handler>"] trusted_hash`
    /// equal to its current hash; otherwise the TUI asks "Trust all". We trust only our own handlers.
    /// Algorithm from codex-rs/hooks/src/engine/discovery.rs (`hook_hash`), verified on 0.160 against hashes the TUI wrote.
    private static func trustCodexHooks(_ hooksFile: URL, config: URL) throws -> Bool {
        guard let data = FileManager.default.contents(atPath: hooksFile.path),
              let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let hooks = root["hooks"] as? [String: Any] else { return false }
        let labels = [
            "UserPromptSubmit": "user_prompt_submit", "Stop": "stop", "SessionEnd": "session_end", "Interrupt": "interrupt",
            "SubagentStart": "subagent_start", "SubagentStop": "subagent_stop",
        ]
        var toml = (try? String(contentsOf: config, encoding: .utf8)) ?? ""
        // Codex keys by the canonical path (/tmp → /private/tmp), so resolve symlinks the same way.
        let keyPath = realpath(hooksFile.path, nil).map { defer { free($0) }; return String(cString: $0) } ?? hooksFile.path
        var changed = false
        for (event, label) in labels {
            for (groupIndex, group) in (hooks[event] as? [[String: Any]] ?? []).enumerated() {
                // A matcher changes the hash in ways not verified here; ours never has one.
                guard group["matcher"] == nil else { continue }
                for (handlerIndex, handler) in (group["hooks"] as? [[String: Any]] ?? []).enumerated() {
                    guard let command = handler["command"] as? String, command.hasPrefix(hookPath + " "),
                          handler.count == 2, handler["type"] as? String == "command" else { continue }
                    let key = "\(keyPath):\(label):\(groupIndex):\(handlerIndex)"
                    let hash = try codexHookHash(label: label, command: command)
                    if setTrustedHash(&toml, key: key, hash: hash) { changed = true }
                }
            }
        }
        if changed { try toml.write(to: config, atomically: true, encoding: .utf8) }
        return changed
    }

    /// sha256 of compact, key-sorted JSON of the normalized hook; timeout defaults to 600, session_end and interrupt to 1
    /// (the Codex hooks doc). Verified for user_prompt_submit/stop/session_end only; a wrong hash = Codex asks «Trust all».
    private static func codexHookHash(label: String, command: String) throws -> String {
        let escaped = try JSONSerialization.data(withJSONObject: [command], options: [.withoutEscapingSlashes])
        let quoted = String(decoding: escaped, as: UTF8.self).dropFirst().dropLast()
        let timeout = label == "session_end" || label == "interrupt" ? 1 : 600
        let json = "{\"event_name\":\"\(label)\",\"hooks\":[{\"async\":false,\"command\":\(quoted),\"timeout\":\(timeout),\"type\":\"command\"}]}"
        return "sha256:" + SHA256.hash(data: Data(json.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Line-level TOML edit: keeps the rest of config.toml byte for byte.
    private static func setTrustedHash(_ toml: inout String, key: String, hash: String) -> Bool {
        let header = "[hooks.state.\"\(key)\"]"
        let entry = "trusted_hash = \"\(hash)\""
        var lines = toml.components(separatedBy: "\n")
        if let start = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == header }) {
            var i = start + 1
            while i < lines.count, !lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("[") {
                if lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("trusted_hash") {
                    guard lines[i].trimmingCharacters(in: .whitespaces) != entry else { return false }
                    lines[i] = entry
                    toml = lines.joined(separator: "\n")
                    return true
                }
                i += 1
            }
            lines.insert(entry, at: start + 1)
            toml = lines.joined(separator: "\n")
            return true
        }
        if !toml.isEmpty && !toml.hasSuffix("\n") { toml += "\n" }
        toml += "\n\(header)\n\(entry)\n"
        return true
    }

    /// Copies the bundled script when it differs, so app updates ship hook fixes too.
    private static func installHook() throws -> Bool {
        guard let source = Bundle.main.url(forResource: "agent-hook", withExtension: "sh") else {
            throw NSError(domain: "AgentPanel", code: 1, userInfo: [NSLocalizedDescriptionKey: "в приложении нет agent-hook.sh"])
        }
        let data = try Data(contentsOf: source)
        if FileManager.default.contents(atPath: hookPath) == data { return false }
        let target = URL(fileURLWithPath: hookPath)
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: target, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: hookPath)
        return true
    }

    /// Rewrites legacy-path entries to `hookPath`, then adds `{"hooks":[{"type":"command","command":"<hook> <arg>"}]}`
    /// to each event that lacks it; keeps everything else.
    /// Note: JSONSerialization does not keep key order, so a rewritten file comes out sorted.
    private static func merge(into url: URL, events: [String: String]) throws -> Bool {
        var root: [String: Any] = [:]
        if let data = FileManager.default.contents(atPath: url.path), !data.isEmpty {
            guard let parsed = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw NSError(domain: "AgentPanel", code: 2, userInfo: [NSLocalizedDescriptionKey: "\(url.path): не JSON-объект"])
            }
            root = parsed
        }
        var hooks = root["hooks"] as? [String: Any] ?? [:]
        var changed = false
        for event in hooks.keys.sorted() {
            guard let groups = hooks[event] as? [[String: Any]],
                  let migrated = migrateLegacy(groups) else { continue }
            hooks[event] = migrated.isEmpty ? nil : migrated
            changed = true
        }
        for (event, arg) in events.sorted(by: { $0.key < $1.key }) {
            let command = "\(hookPath) \(arg)"
            var groups = hooks[event] as? [[String: Any]] ?? []
            let present = groups.contains { group in
                (group["hooks"] as? [[String: Any]] ?? []).contains { $0["command"] as? String == command }
            }
            guard !present else { continue }
            groups.append(["hooks": [["type": "command", "command": command]]])
            hooks[event] = groups
            changed = true
        }
        guard changed else { return false }
        root["hooks"] = hooks
        if FileManager.default.fileExists(atPath: url.path) {
            let backup = url.appendingPathExtension("agent-panel-backup")
            try? FileManager.default.removeItem(at: backup)
            try FileManager.default.copyItem(at: url, to: backup)
        }
        var data = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        data.append(0x0A)
        try data.write(to: url, options: .atomic)
        return true
    }

    /// One event's groups with LidAwake-era handlers moved to `hookPath` in place (same group, same position);
    /// a handler whose new command the event already has is dropped instead. nil = no legacy handlers.
    private static func migrateLegacy(_ groups: [[String: Any]]) -> [[String: Any]]? {
        let prefix = legacyHookPath + " "
        var seen = Set(groups.flatMap { ($0["hooks"] as? [[String: Any]] ?? []).compactMap { $0["command"] as? String } })
        var found = false
        var result: [[String: Any]] = []
        for var group in groups {
            guard let handlers = group["hooks"] as? [[String: Any]] else { result.append(group); continue }
            var kept: [[String: Any]] = []
            for var handler in handlers {
                guard let command = handler["command"] as? String, command.hasPrefix(prefix) else { kept.append(handler); continue }
                found = true
                let renamed = hookPath + " " + command.dropFirst(prefix.count)
                guard !seen.contains(renamed) else { continue }
                seen.insert(renamed)
                handler["command"] = renamed
                kept.append(handler)
            }
            // A group left empty held only dropped duplicates.
            if kept.isEmpty && !handlers.isEmpty { continue }
            group["hooks"] = kept
            result.append(group)
        }
        return found ? result : nil
    }
}

// MARK: - Root

/// Everything Agent Panel runs as root. The sudoers rule is built from this list, so it always matches what we run.
enum RootCommand: Equatable {
    case disableSleep(Bool)
    /// Kills whatever blocked the graceful shutdown.
    case shutdownNow

    static let all: [RootCommand] = [.disableSleep(true), .disableSleep(false), .shutdownNow]

    var argv: [String] {
        switch self {
        case .disableSleep(let on): return [PowerManagement.pmsetPath, "-a", "disablesleep", on ? "1" : "0"]
        case .shutdownNow: return ["/sbin/shutdown", "-h", "now"]
        }
    }
}

/// One sudoers rule for all of `RootCommand`, installed via the standard macOS password dialog; `sudo -n` to run.
enum Root {
    enum Failure: Error {
        /// No NOPASSWD rule (yet, or an outdated one): ask the user to install it.
        case notPermitted
        case failed(String)
    }

    private static let target = "/etc/sudoers.d/agent-panel"
    /// LidAwake's rule: same text, removed by the next `install`.
    private static let legacyTarget = "/etc/sudoers.d/lidawake"

    static var rule: String {
        "\(NSUserName()) ALL=(root) NOPASSWD: " + RootCommand.all.map { $0.argv.joined(separator: " ") }.joined(separator: ", ") + "\n"
    }

    static func run(_ command: RootCommand) -> Result<Void, Failure> {
        let result = Shell.run("/usr/bin/sudo", ["-n"] + command.argv)
        guard result.status != 0 else { return .success(()) }
        let text = ((result.stderr ?? "") + (result.stdout ?? "")).trimmingCharacters(in: .whitespacesAndNewlines)
        return .failure(text.localizedCaseInsensitiveContains("password") ? .notPermitted : .failed(text))
    }

    /// Every command has a NOPASSWD rule. `sudo -l <cmd>` also says yes for `(ALL) ALL`, so read the rules themselves.
    /// LidAwake's leftover rule counts as missing, so one password prompt moves it to `target`.
    static func check() -> Result<Void, Failure> {
        if FileManager.default.fileExists(atPath: legacyTarget) { return .failure(.notPermitted) }
        guard let rules = Shell.run("/usr/bin/sudo", ["-n", "-l"]).stdout else { return .failure(.notPermitted) }
        let lines = rules.split(separator: "\n").filter { $0.contains("NOPASSWD") }
        let granted = RootCommand.all.allSatisfy { command in lines.contains { $0.contains(command.argv.joined(separator: " ")) } }
        return granted ? .success(()) : .failure(.notPermitted)
    }

    enum InstallError: Error {
        case cancelled
        case failed(String)
    }

    /// Asks for the admin password; visudo validates the file before it goes in, a broken sudoers locks out sudo.
    static func install() -> Result<Void, InstallError> {
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("agent-panel.sudoers")
        do {
            try rule.write(to: temp, atomically: true, encoding: .utf8)
        } catch {
            return .failure(.failed(error.localizedDescription))
        }
        let shell = "/usr/sbin/visudo -cf '\(temp.path)' && /usr/bin/install -m 440 -o root -g wheel '\(temp.path)' \(target) && /bin/rm -f \(legacyTarget)"
        let source = "do shell script \"\(shell)\" with prompt \"Agent Panel нужно разрешение один раз, чтобы управлять сном и выключением.\" with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&error)
        try? FileManager.default.removeItem(at: temp)
        guard let error else { return .success(()) }
        if (error[NSAppleScript.errorNumber] as? Int) == -128 { return .failure(.cancelled) }
        return .failure(.failed(error[NSAppleScript.errorMessage] as? String ?? "\(error)"))
    }
}

// MARK: - Icons

enum Icons {
    private static var cache: [Int: NSImage] = [:]

    /// Laptop with badges: cup top-left (idle), power top-centre (shut down after agents), sun top-right (lid).
    static func image(lidAwake: Bool, idleAwake: Bool, shutdownArmed: Bool) -> NSImage {
        let key = (lidAwake ? 1 : 0) | (idleAwake ? 2 : 0) | (shutdownArmed ? 4 : 0)
        if let cached = cache[key] { return cached }
        let image = make(lidAwake: lidAwake, idleAwake: idleAwake, shutdownArmed: shutdownArmed)
        cache[key] = image
        return image
    }

    static func make(lidAwake: Bool, idleAwake: Bool, shutdownArmed: Bool) -> NSImage {
        let canvas = NSSize(width: 22, height: 16)
        let image = NSImage(size: canvas, flipped: false) { rect in
            guard let laptop = symbol("laptopcomputer", pointSize: 12, weight: .regular) else { return false }
            let laptopOrigin = NSPoint(
                x: rect.midX - laptop.size.width / 2,
                y: rect.midY - laptop.size.height / 2
            )
            laptop.draw(at: laptopOrigin, from: .zero, operation: .sourceOver, fraction: 1)

            var badges: [(NSImage, NSPoint)] = []
            var screenBadge: (NSImage, NSPoint)?
            if lidAwake, let sun = symbol("sun.max.fill", pointSize: 6, weight: .bold) {
                badges.append((sun, NSPoint(x: rect.maxX - sun.size.width, y: rect.maxY - sun.size.height)))
            }
            if idleAwake, let cup = symbol("cup.and.saucer.fill", pointSize: 6, weight: .bold) {
                badges.append((cup, NSPoint(x: rect.minX, y: rect.maxY - cup.size.height)))
            }
            // Inside the empty screen: no hole needed, never collides with the corner badges.
            if shutdownArmed, let power = symbol("power", pointSize: 5, weight: .heavy) {
                let screenMidY = laptopOrigin.y + laptop.size.height * 0.58
                screenBadge = (power, NSPoint(x: rect.midX - power.size.width / 2, y: screenMidY - power.size.height / 2))
            }
            // All holes first: a later hole must not bite into an earlier badge.
            badges.forEach { punchHole(for: $0.0, at: $0.1) }
            (badges + [screenBadge].compactMap { $0 }).forEach { $0.0.draw(at: $0.1, from: .zero, operation: .sourceOver, fraction: 1) }
            return true
        }
        image.isTemplate = true
        return image
    }

    /// Punch a hole in the laptop outline so the badge reads clearly.
    private static func punchHole(for symbol: NSImage, at origin: NSPoint) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setBlendMode(.destinationOut)
        NSColor.black.setFill()
        NSBezierPath(ovalIn: NSRect(origin: origin, size: symbol.size).insetBy(dx: -1.5, dy: -1.5)).fill()
        context.restoreGState()
    }

    private static func symbol(_ name: String, pointSize: CGFloat, weight: NSFont.Weight) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: pointSize, weight: weight))
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {

    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var awake = false

    private let menu = NSMenu()
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    /// Background root failures land here (no modal from a timer). `notPermitted` is clickable: asks for the rights.
    private let errorLine = NSMenuItem(title: "", action: #selector(errorLineClicked), keyEquivalent: "")
    private var backgroundError: Root.Failure?
    private let toggleItem = NSMenuItem(title: "Не засыпать при закрытой крышке", action: #selector(toggle), keyEquivalent: "")
    private let idleItem = NSMenuItem(title: "Не засыпать от бездействия (экран гаснет)", action: #selector(toggleIdle), keyEquivalent: "")
    private let agentsItem = NSMenuItem(title: "Выключить Mac, когда агенты закончат работу", action: #selector(toggleAgents), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Запускать при входе", action: #selector(toggleLoginItem), keyEquivalent: "")
    private let limitsAnchor = NSMenuItem.separator()
    private var limitItems: [NSMenuItem] = []
    private var limits: [String: LimitsCache] = [:]

    /// Owners of disablesleep=1. Persisted so a restart can release what agents held.
    private static let ownersKey = "sleepOwners"
    private var owners: Set<SleepOwner.Owner> {
        get { Set((UserDefaults.standard.stringArray(forKey: Self.ownersKey) ?? []).compactMap(SleepOwner.Owner.init)) }
        set { UserDefaults.standard.set(newValue.map(\.rawValue).sorted(), forKey: Self.ownersKey) }
    }
    private var shutdown: AgentShutdown.State = .off
    /// Shown exactly while `shutdown` is `.countdown`.
    private var countdownWindow: (timer: Timer, panel: NSPanel, label: NSTextField)?
    private var busyAgents: [AgentActivity.Session] = []

    private static let addedProvidersKey = "limitProviders"
    private var addedProviders: [UsageLimits.Provider] {
        let ids = UserDefaults.standard.stringArray(forKey: Self.addedProvidersKey) ?? ["claude", "codex"]
        return ids.compactMap { id in UsageLimits.providers.first { $0.id == id } }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.migrateLidAwakeDefaults()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        // Before 2026-12 one flag said «held for agents».
        if UserDefaults.standard.bool(forKey: "agentsHoldActive") { owners = [.agents] }
        UserDefaults.standard.removeObject(forKey: "agentsHoldActive")
        buildMenu()
        item.menu = menu
        tick()
        rebuildLimits()
        refreshLimits()
        // .common: keeps ticking while a modal alert or the menu is open.
        let ticker = Timer(timeInterval: 10, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(ticker, forMode: .common)
        timer = ticker
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(tick), name: NSWorkspace.didWakeNotification, object: nil
        )
        registerLoginItemOnFirstLaunch()
    }

    /// Before the rename (2026-12) the app was LidAwake: take its settings once, while ours are still empty.
    /// Everything but the autostart flag: the new bundle registers its own login item on first launch.
    private static func migrateLidAwakeDefaults() {
        let defaults = UserDefaults.standard
        guard let id = Bundle.main.bundleIdentifier, defaults.persistentDomain(forName: id)?.isEmpty ?? true,
              var old = defaults.persistentDomain(forName: "com.usorok.lidawake"), !old.isEmpty else { return }
        old["didAttemptLoginItemRegistration"] = nil
        defaults.setPersistentDomain(old, forName: id)
    }

    private func buildMenu() {
        menu.autoenablesItems = false
        menu.delegate = self
        statusLine.isEnabled = false
        toggleItem.target = self
        idleItem.target = self
        agentsItem.target = self
        loginItem.target = self
        menu.addItem(statusLine)
        errorLine.target = self
        menu.addItem(errorLine)
        menu.addItem(toggleItem)
        menu.addItem(idleItem)
        menu.addItem(agentsItem)
        menu.addItem(limitsAnchor)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Выйти", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
    }

    // MARK: Actions

    func menuWillOpen(_ menu: NSMenu) {
        awake = PowerManagement.isSleepDisabled() ?? false
        busyAgents = shutdown == .off ? [] : AgentActivity.busySessions(now: Date())
        render()
        refreshLimits()
    }

    func applicationWillTerminate(_ notification: Notification) {
        var wish = owners
        wish.remove(.agents)
        if wish != owners { setOwners(wish, interactive: false) }
    }

    /// Only the user's own wish; while agents hold sleep too, `pmset` may not change at all.
    @objc private func toggle() {
        readSleep()
        var wish = owners
        if wish.contains(.manual) { wish.remove(.manual) } else { wish.insert(.manual) }
        setOwners(wish, interactive: true) { [weak self] in self?.toggle() }
        render()
    }

    private func readSleep() {
        let system = PowerManagement.isSleepDisabled()
        awake = system ?? false
        owners = SleepOwner.adopt(owners, system: system)
    }

    /// Brings disablesleep in line with `wish`; stores it only if `pmset` agreed.
    @discardableResult
    private func setOwners(_ wish: Set<SleepOwner.Owner>, interactive: Bool, retry: (() -> Void)? = nil) -> Bool {
        if let want = SleepOwner.command(wish, system: awake) {
            guard root(Root.run(.disableSleep(want)), interactive: interactive, retry: retry) else { return false }
            awake = want
        }
        owners = wish
        return true
    }

    @objc private func toggleIdle() {
        if !IdleSleepAssertion.set(!IdleSleepAssertion.isHeld) {
            presentGeneric("Не удалось включить", "IOPMAssertionCreateWithName вернул ошибку")
        }
        render()
    }

    @objc private func toggleAgents() {
        readSleep()
        if shutdown != .off {
            send(.disarm)
        } else {
            guard root(Root.check(), interactive: true, retry: { [weak self] in self?.toggleAgents() }) else { return }
            guard setUpAgents() else { return }
            send(.arm)
        }
        tick()
    }

    /// Wires the hooks (and Codex trust) before arming; silent unless it fails.
    private func setUpAgents() -> Bool {
        do {
            try AgentSetup.run()
            return true
        } catch {
            presentGeneric("Не удалось подключить агентов", error.localizedDescription)
            return false
        }
    }

    @objc private func toggleLoginItem() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            presentGeneric("Не удалось изменить автозапуск", error.localizedDescription)
        }
        render()
    }

    private func registerLoginItemOnFirstLaunch() {
        let key = "didAttemptLoginItemRegistration"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        try? SMAppService.mainApp.register()
    }

    // MARK: State

    /// Timer, wake, the countdown deadline: read the system, let the blocks decide, run, draw.
    @objc private func tick() {
        readSleep()
        busyAgents = shutdown == .off ? [] : AgentActivity.busySessions(now: Date())
        send(.tick(busy: !busyAgents.isEmpty, now: Date()))
        render()
    }

    /// Draws state only: no pmset writes, no transitions. Safe from menuWillOpen.
    private func render() {
        let idle = IdleSleepAssertion.isHeld
        let manual = owners.contains(.manual)
        let button = statusItem?.button
        button?.image = Icons.image(lidAwake: awake, idleAwake: idle, shutdownArmed: shutdown != .off)
        var lines = [awake ? "Крышка закрыта — ноут НЕ засыпает" : "Крышка закрыта — ноут засыпает"]
        if idle { lines.append("Бездействие — НЕ засыпает") }
        if shutdown != .off { lines.append(armedText) }
        button?.toolTip = lines.joined(separator: "\n")
        statusLine.title = shutdown != .off ? "Сейчас: " + armedText
            : awake || idle ? "Сейчас: не засыпает" : "Сейчас: засыпает как обычно"
        toggleItem.state = manual ? .on : .off
        idleItem.state = idle ? .on : .off
        agentsItem.state = shutdown != .off ? .on : .off
        errorLine.isHidden = backgroundError == nil
        errorLine.isEnabled = backgroundError.map { if case .notPermitted = $0 { return true } else { return false } } ?? false
        errorLine.title = backgroundError.map(Self.errorText) ?? ""
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private var armedText: String {
        switch shutdown {
        case .off, .waiting: return "выключусь, когда агент начнёт и закончит ход"
        case .busy: return "выключусь после агентов: " + AgentActivity.summary(busyAgents)
        case .quiet(let until):
            return "агенты затихли — через \(Self.secondsLeft(until)) с спрошу про выключение"
        case .countdown: return "агенты закончили — выключаюсь"
        case .shuttingDown: return "выключаюсь…"
        }
    }

    private static func secondsLeft(_ date: Date) -> Int { max(0, Int(date.timeIntervalSinceNow.rounded(.up))) }

    /// Runs one event through `AgentShutdown` and carries out what it decided.
    private func send(_ event: AgentShutdown.Event) {
        let (state, effects) = AgentShutdown.reduce(shutdown, event)
        shutdown = state
        applyAgentsHold() // before the effects: sleepIfLidClosed needs disablesleep already released
        for effect in effects {
            switch effect {
            case .shutdownGraceful: Shutdown.graceful()
            case .shutdownForce: root(Root.run(.shutdownNow), interactive: false)
            case .sleepIfLidClosed: if !awake && Clamshell.isClosed { Clamshell.sleepNow() }
            }
        }
        syncCountdownWindow()
    }

    /// Agents own disablesleep exactly while `AgentShutdown` holds sleep.
    private func applyAgentsHold() {
        var wish = owners
        if shutdown.holdsSleep { wish.insert(.agents) } else { wish.remove(.agents) }
        if wish != owners { setOwners(wish, interactive: false) }
    }

    // MARK: Shutdown countdown

    /// Non-modal, so the 10 s tick keeps running and a new agent turn can still cancel it.
    private func syncCountdownWindow() {
        guard case .countdown(let deadline) = shutdown else {
            countdownWindow?.timer.invalidate()
            countdownWindow?.panel.orderOut(nil)
            countdownWindow = nil
            return
        }
        if countdownWindow == nil {
            let (panel, label) = makeCountdownPanel()
            let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.countdownTick() }
            RunLoop.main.add(timer, forMode: .common)
            countdownWindow = (timer, panel, label)
            NSApp.activate(ignoringOtherApps: true)
            panel.center()
            panel.makeKeyAndOrderFront(nil)
        }
        countdownWindow?.label.stringValue = "Выключение через \(Self.secondsLeft(deadline)) с. Новый ход агента тоже отменит."
    }

    /// Own small panel, not NSAlert: a non-modal NSAlert is never laid out and shows stray buttons and a cut text.
    private func makeCountdownPanel() -> (NSPanel, NSTextField) {
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 10),
                            styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = "Agent Panel"
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false

        let title = NSTextField(labelWithString: "Агенты закончили — выключаю Mac")
        title.font = .boldSystemFont(ofSize: NSFont.systemFontSize + 1)
        let label = NSTextField(wrappingLabelWithString: "")
        label.preferredMaxLayoutWidth = 340
        let cancel = NSButton(title: "Отмена", target: self, action: #selector(cancelShutdownClicked))
        cancel.keyEquivalent = "\r"
        cancel.bezelColor = .systemRed

        let stack = NSStackView(views: [title, label, cancel])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 18, right: 20)
        stack.setCustomSpacing(16, after: label)
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.contentView = NSView()
        panel.contentView!.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: panel.contentView!.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: panel.contentView!.trailingAnchor),
            stack.topAnchor.constraint(equalTo: panel.contentView!.topAnchor),
            stack.bottomAnchor.constraint(equalTo: panel.contentView!.bottomAnchor),
            stack.widthAnchor.constraint(equalToConstant: 380),
            label.widthAnchor.constraint(equalToConstant: 340),
            cancel.widthAnchor.constraint(equalToConstant: 340),
        ])
        label.stringValue = "Выключение через 60 с. Новый ход агента тоже отменит."
        panel.layoutIfNeeded()
        return (panel, label)
    }

    /// Every second while the window shows; at the deadline a full refresh lets `AgentShutdown` move on.
    private func countdownTick() {
        if case .countdown(let deadline) = shutdown, Date() >= deadline { tick() } else { syncCountdownWindow() }
    }

    @objc private func cancelShutdownClicked() {
        readSleep()
        send(.disarm)
        render()
    }

    private func refreshLimits() {
        let now = Date()
        for provider in addedProviders {
            let cache = limits[provider.id] ?? LimitsCache()
            guard cache.shouldFetch(now) else { continue }
            limits[provider.id] = cache.started(now)
            Task { @MainActor in
                let result = await provider.fetch()
                // Unchecked while the request was in flight: drop the answer.
                guard addedProviders.contains(where: { $0.id == provider.id }), let current = limits[provider.id] else { return }
                limits[provider.id] = current.apply(result, login: provider.login)
                rebuildLimits()
            }
        }
    }

    /// Limits section: header + indented rows per added provider, then the provider checklist.
    private func rebuildLimits() {
        limitItems.forEach(menu.removeItem)
        limitItems = []
        let added = addedProviders
        for provider in added {
            let header = NSMenuItem(title: "", action: nil, keyEquivalent: "")
            let plan = limits[provider.id]?.plan.map { " · \($0)" } ?? ""
            header.attributedTitle = NSAttributedString(
                string: (provider.name + plan).uppercased(),
                attributes: [.font: NSFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: NSColor.secondaryLabelColor]
            )
            header.isEnabled = false
            limitItems.append(header)
            for limit in limits[provider.id]?.rows ?? [.init(title: "…")] {
                let row = NSMenuItem(title: limit.title, action: #selector(openLogin(_:)), keyEquivalent: "")
                row.target = self
                row.representedObject = limit.login
                row.isEnabled = limit.login != nil
                row.indentationLevel = 1
                if let window = limit.window {
                    row.view = LimitRowView(window)
                }
                limitItems.append(row)
            }
        }

        let pick = NSMenuItem(title: "Список провайдеров", action: nil, keyEquivalent: "")
        let pickMenu = NSMenu()
        pickMenu.autoenablesItems = false
        for provider in UsageLimits.providers {
            let item = NSMenuItem(title: provider.name, action: #selector(toggleProvider(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = provider.id
            item.state = added.contains { $0.id == provider.id } ? .on : .off
            pickMenu.addItem(item)
        }
        pick.submenu = pickMenu
        limitItems.append(pick)

        var index = menu.index(of: limitsAnchor)
        for item in limitItems {
            index += 1
            menu.insertItem(item, at: index)
        }
    }

    @objc private func toggleProvider(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        let ids = addedProviders.map(\.id)
        let wasAdded = ids.contains(id)
        // Keep registry order so the menu doesn't reshuffle.
        let updated = UsageLimits.providers.map(\.id).filter { wasAdded ? ids.contains($0) && $0 != id : ids.contains($0) || $0 == id }
        UserDefaults.standard.set(updated, forKey: Self.addedProvidersKey)
        limits[id] = nil
        rebuildLimits()
        if !wasAdded { refreshLimits() }
    }

    /// Opens Terminal with the CLI's own login: a .command file needs no Automation permission, unlike AppleScript.
    @objc private func openLogin(_ sender: NSMenuItem) {
        guard let command = sender.representedObject as? String else { return }
        let script = FileManager.default.temporaryDirectory.appendingPathComponent("agent-panel.login.command")
        do {
            try "#!/bin/zsh -l\n\(command)\n".write(to: script, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
            NSWorkspace.shared.open(script)
        } catch {
            presentGeneric("Не удалось открыть Терминал", error.localizedDescription)
        }
    }

    // MARK: Errors

    /// The one channel for root results. A click (`interactive`) gets a window — for missing rights «Разрешить…»
    /// and then `retry`; a timer gets a menu line instead, never a modal.
    @discardableResult
    private func root(_ result: Result<Void, Root.Failure>, interactive: Bool, retry: (() -> Void)? = nil) -> Bool {
        switch result {
        case .success:
            backgroundError = nil
            return true
        case .failure(let error):
            if interactive { present(error, retry: retry) } else { backgroundError = error }
            return false
        }
    }

    private static func errorText(_ error: Root.Failure) -> String {
        switch error {
        case .notPermitted: return "Нет прав root — нажми, чтобы выдать"
        case .failed(let details): return "Ошибка sudo: \(details)"
        }
    }

    @objc private func errorLineClicked() {
        present(.notPermitted) { [weak self] in
            self?.backgroundError = nil
            self?.render()
        }
    }

    /// `retry` runs after the rule is installed, so the click the user made still takes effect.
    private func present(_ error: Root.Failure, retry: (() -> Void)? = nil) {
        switch error {
        case .notPermitted:
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Нужно разрешение один раз"
            alert.informativeText = """
            Чтобы не засыпать с закрытой крышкой и выключать Mac, Agent Panel нужны права администратора. \
            macOS попросит пароль от этого Mac — больше спрашивать не будет.
            """
            alert.addButton(withTitle: "Разрешить…")
            alert.addButton(withTitle: "Не сейчас")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            switch Root.install() {
            case .success:
                retry?()
            case .failure(.cancelled):
                break
            case .failure(.failed(let details)):
                presentGeneric("Не удалось выдать разрешение", details)
            }
        case .failed(let details):
            presentGeneric("Команда вернула ошибку", details)
        }
    }

    private func presentGeneric(_ title: String, _ details: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = details
        alert.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
