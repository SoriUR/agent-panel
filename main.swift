import AppKit
import CryptoKit
import IOKit.pwr_mgt
import ServiceManagement

// MARK: - Strings

/// Interface language, picked in Settings; Russian until the user changes it.
enum Language: String, CaseIterable {
    case ru, en

    static let defaultsKey = "uiLanguage"

    static var current: Language {
        get { Language(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .ru }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey) }
    }
}

/// Every interface string, in both languages. `L.t(.key, args…)` formats it for the current language;
/// `%@` takes a string, `%d` an Int, in the same order in both tables.
enum L {
    enum Key: String, CaseIterable {
        // Menu
        case menuLid, menuIdle, menuShutdown, menuSettings, menuQuit
        case nowPrefix, nowAwake, nowNormal
        // Status icon tooltip
        case tipLidAwake, tipLidSleeps, tipIdle, tipAgents, tipNoAgents
        // Shutdown mode
        case armedWaiting, armedBusy, armedQuiet, armedCountdown, armedShuttingDown
        case countdownTitle, countdownText
        // Agent summary
        case agentsWaiting, subagents
        // Usage limits
        case limitsEmpty, limitsNotLoggedIn, limitsTokenExpired, limitsRateLimited, limitsError
        // Settings window
        case settingsTitle, providersHeader, agentStatus, launchAtLogin, languageHeader, languageRu, languageEn
        case hooksHeader, hooksNone, hooksIn, removeHooks
        case removeHooksTitle, removeHooksText, remove, cancel
        // Root rights
        case rootMissing, rootSudoError, rootTitle, rootText, rootAllow, rootNotNow, rootPrompt
        // Errors
        case failIdle, failIdleDetails, failAgents, failLoginItem, failRemoveHooks, failTerminal, failGrant, failCommand
        case errNoHookScript, errNotJSON
    }

    static func t(_ key: Key, _ args: CVarArg...) -> String {
        let format = table(Language.current)[key] ?? en[key] ?? key.rawValue
        return args.isEmpty ? format : String(format: format, arguments: args)
    }

    static func table(_ language: Language) -> [Key: String] {
        switch language {
        case .ru: return ru
        case .en: return en
        }
    }

    // BEGIN ru table: the only place Cyrillic is allowed.
    static let ru: [Key: String] = [
        .menuLid: "Не засыпать при закрытой крышке",
        .menuIdle: "Не засыпать от бездействия (экран гаснет)",
        .menuShutdown: "Выключить Mac, когда агенты закончат работу",
        .menuSettings: "Настройки…",
        .menuQuit: "Выйти",
        .nowPrefix: "Сейчас: %@",
        .nowAwake: "не засыпает",
        .nowNormal: "засыпает как обычно",
        .tipLidAwake: "Крышка закрыта — ноут НЕ засыпает",
        .tipLidSleeps: "Крышка закрыта — ноут засыпает",
        .tipIdle: "Бездействие — НЕ засыпает",
        .tipAgents: "Агенты: %@",
        .tipNoAgents: "Агенты: никто не работает",
        .armedWaiting: "выключусь, когда агент начнёт и закончит ход",
        .armedBusy: "выключусь после агентов: %@",
        .armedQuiet: "агенты затихли — через %d с спрошу про выключение",
        .armedCountdown: "агенты закончили — выключаюсь",
        .armedShuttingDown: "выключаюсь…",
        .countdownTitle: "Агенты закончили — выключаю Mac",
        .countdownText: "Выключение через %d с. Новый ход агента тоже отменит.",
        .agentsWaiting: "ждут: %@",
        .subagents: " (субагентов %d)",
        .limitsEmpty: "лимитов нет в ответе",
        .limitsNotLoggedIn: "не залогинен — войти…",
        .limitsTokenExpired: "токен протух — войти…",
        .limitsRateLimited: "сервер просит подождать, обновлю через %d мин",
        .limitsError: "ошибка: %@",
        .settingsTitle: "Настройки",
        .providersHeader: "Провайдеры лимитов",
        .agentStatus: "Статус агентов в иконке",
        .launchAtLogin: "Запускать при входе",
        .languageHeader: "Язык",
        .languageRu: "Русский",
        .languageEn: "English",
        .hooksHeader: "Хуки агентов",
        .hooksNone: "Не установлены",
        .hooksIn: "Установлены: %@",
        .removeHooks: "Удалить хуки",
        .removeHooksTitle: "Удалить хуки Agent Panel из Claude Code и Codex?",
        .removeHooksText: "Статус агентов в иконке и выключение после агентов перестанут работать и будут выключены. Включишь любую из них снова — хуки поставятся заново.",
        .remove: "Удалить",
        .cancel: "Отмена",
        .rootMissing: "Нет прав root — нажми, чтобы выдать",
        .rootSudoError: "Ошибка sudo: %@",
        .rootTitle: "Нужно разрешение один раз",
        .rootText: "Чтобы не засыпать с закрытой крышкой и выключать Mac, Agent Panel нужны права администратора. macOS попросит пароль от этого Mac — больше спрашивать не будет.",
        .rootAllow: "Разрешить…",
        .rootNotNow: "Не сейчас",
        .rootPrompt: "Agent Panel нужно разрешение один раз, чтобы управлять сном и выключением.",
        .failIdle: "Не удалось включить",
        .failIdleDetails: "IOPMAssertionCreateWithName вернул ошибку",
        .failAgents: "Не удалось подключить агентов",
        .failLoginItem: "Не удалось изменить автозапуск",
        .failRemoveHooks: "Не удалось удалить хуки",
        .failTerminal: "Не удалось открыть Терминал",
        .failGrant: "Не удалось выдать разрешение",
        .failCommand: "Команда вернула ошибку",
        .errNoHookScript: "в приложении нет agent-hook.sh",
        .errNotJSON: "%@: не JSON-объект",
    ]
    // END ru table

    static let en: [Key: String] = [
        .menuLid: "Keep awake with lid closed",
        .menuIdle: "Keep awake when idle (display sleeps)",
        .menuShutdown: "Shut down Mac when agents finish",
        .menuSettings: "Settings…",
        .menuQuit: "Quit",
        .nowPrefix: "Now: %@",
        .nowAwake: "staying awake",
        .nowNormal: "sleeping as usual",
        .tipLidAwake: "Lid closed — Mac stays awake",
        .tipLidSleeps: "Lid closed — Mac sleeps",
        .tipIdle: "Idle — Mac stays awake",
        .tipAgents: "Agents: %@",
        .tipNoAgents: "Agents: none working",
        .armedWaiting: "will shut down once an agent starts and finishes a turn",
        .armedBusy: "will shut down after agents: %@",
        .armedQuiet: "agents are quiet — asking to shut down in %d s",
        .armedCountdown: "agents finished — shutting down",
        .armedShuttingDown: "shutting down…",
        .countdownTitle: "Agents finished — shutting down Mac",
        .countdownText: "Shutting down in %d s. A new agent turn cancels it too.",
        .agentsWaiting: "waiting: %@",
        .subagents: " (subagents: %d)",
        .limitsEmpty: "no limits in the response",
        .limitsNotLoggedIn: "not logged in — log in…",
        .limitsTokenExpired: "token expired — log in…",
        .limitsRateLimited: "server asked to wait, retrying in %d min",
        .limitsError: "error: %@",
        .settingsTitle: "Settings",
        .providersHeader: "Usage limits",
        .agentStatus: "Agent status in icon",
        .launchAtLogin: "Launch at login",
        .languageHeader: "Language",
        .languageRu: "Russian",
        .languageEn: "English",
        .hooksHeader: "Agent hooks",
        .hooksNone: "Not installed",
        .hooksIn: "Installed: %@",
        .removeHooks: "Remove hooks",
        .removeHooksTitle: "Remove Agent Panel hooks from Claude Code and Codex?",
        .removeHooksText: "Agent status in the icon and shutdown after agents will stop working and be turned off. Turn either one back on to reinstall the hooks.",
        .remove: "Remove",
        .cancel: "Cancel",
        .rootMissing: "No root rights — click to grant",
        .rootSudoError: "sudo error: %@",
        .rootTitle: "Permission needed once",
        .rootText: "To keep the Mac awake with the lid closed and to shut it down, Agent Panel needs administrator rights. macOS will ask for this Mac's password — just this once.",
        .rootAllow: "Allow…",
        .rootNotNow: "Not Now",
        .rootPrompt: "Agent Panel needs permission once to manage sleep and shutdown.",
        .failIdle: "Couldn't turn it on",
        .failIdleDetails: "IOPMAssertionCreateWithName returned an error",
        .failAgents: "Couldn't set up agent hooks",
        .failLoginItem: "Couldn't change launch at login",
        .failRemoveHooks: "Couldn't remove hooks",
        .failTerminal: "Couldn't open Terminal",
        .failGrant: "Couldn't grant permission",
        .failCommand: "Command failed",
        .errNoHookScript: "agent-hook.sh is missing from the app",
        .errNotJSON: "%@: not a JSON object",
    ]
}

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
                "Agent Panel: prevent idle sleep" as CFString,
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

    // New providers go here; the settings window lists them with checkboxes.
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
            return [Row(title: L.t(.limitsEmpty))]
        case .success(let usage):
            return usage.windows.map { Row(title: $0.label, window: $0) }
        case .failure(.notLoggedIn):
            return [Row(title: L.t(.limitsNotLoggedIn), login: login)]
        case .failure(.tokenExpired):
            return [Row(title: L.t(.limitsTokenExpired), login: login)]
        case .failure(.rateLimited(let until)):
            let minutes = max(1, Int((until.timeIntervalSinceNow / 60).rounded(.up)))
            return [Row(title: L.t(.limitsRateLimited, minutes))]
        case .failure(.other(let details)):
            return [Row(title: L.t(.limitsError, details))]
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

    /// The answer the menu shows; rows are built from it on every redraw, so they follow the interface language.
    var shown: Result<UsageLimits.Usage, UsageLimits.Failure>? = nil
    var login = ""
    var plan: String? = nil
    var nextFetch: Date = .distantPast
    var hasData = false

    var rows: [UsageLimits.Row]? { shown.map { UsageLimits.rows($0, login: login) } }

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
        next.shown = result
        next.login = login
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

/// Agent sessions that are working or waiting for the user, from markers written by `agent-panel-agent-hook`
/// (Claude Code / Codex hooks). The marker contract (names, fields, what counts as alive) is the comment at the top
/// of agent-hook.sh. Reading the folders is `snapshot`; everything after that (`sessions`, `Snapshot`) is pure.
enum AgentActivity {
    static let stateDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/state/agent-panel")
    /// Ctrl+C doesn't fire Stop, so a marker whose transcript went quiet this long counts as finished.
    /// Generous: a false "finished" here powers the Mac off mid-work.
    static let staleAfter: TimeInterval = 30 * 60
    /// A permission dialog may sit for hours while nobody is at the Mac; the transcript is quiet the whole time.
    /// Long enough for that, short enough that a missed «answered» doesn't keep the dot yellow forever.
    static let waitingStaleAfter: TimeInterval = 2 * 3600
    static let folders = ["busy", "waiting"]
    /// The hook's «cleared at» notes (they keep a slow, older hook from re-adding a marker); only needed for seconds.
    static let goneDir = "gone"
    static let goneKeepFor: TimeInterval = 3600

    struct Session: Equatable {
        let id: String
        let agent: String
        /// Live subagents of this session (markers `<session>.<agent_id>`).
        var subagents = 0
    }

    /// One marker file as read from disk; `alive` = its agent process still runs.
    struct Marker {
        let name: String
        let agent: String
        let alive: Bool
        /// Newest of the marker's and its transcript's modification dates.
        let lastSign: Date
    }

    /// What the icon dot shows. Waiting outranks working: it is the one that needs the user.
    enum Dot: Hashable {
        case none
        /// At least one agent (or subagent) is in a turn.
        case working
        /// At least one agent waits for the user: a permission dialog or an MCP elicitation.
        case waiting
    }

    struct Snapshot: Equatable {
        var busy: [Session] = []
        var waiting: [Session] = []

        /// Waiting counts as busy: the agent hasn't finished, a shutdown must not start.
        var isBusy: Bool { !busy.isEmpty || !waiting.isEmpty }

        var dot: Dot { !waiting.isEmpty ? .waiting : !busy.isEmpty ? .working : .none }

        /// "Claude 2 (subagents: 3), Codex 1 · waiting: Claude 1"
        var summary: String {
            let parts = [AgentActivity.summary(busy), waiting.isEmpty ? "" : L.t(.agentsWaiting, AgentActivity.summary(waiting))]
            return parts.filter { !$0.isEmpty }.joined(separator: " · ")
        }
    }

    static func snapshot(in dir: URL = stateDir, now: Date) -> Snapshot {
        sweepGone(dir.appendingPathComponent(goneDir), now: now)
        return Snapshot(
            busy: sessions(readMarkers(dir.appendingPathComponent(folders[0])), staleAfter: staleAfter, now: now),
            waiting: sessions(readMarkers(dir.appendingPathComponent(folders[1])), staleAfter: waitingStaleAfter, now: now)
        )
    }

    /// One note per marker name ever cleared, written on every tool call: drop the old ones.
    private static func sweepGone(_ dir: URL, now: Date) {
        let fm = FileManager.default
        for name in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] {
            let path = dir.appendingPathComponent(name).path
            if now.timeIntervalSince(modified(path) ?? .distantPast) > goneKeepFor { try? fm.removeItem(atPath: path) }
        }
    }

    /// A session counts while its own marker or any of its subagent markers is alive and fresh.
    static func sessions(_ markers: [Marker], staleAfter: TimeInterval, now: Date) -> [Session] {
        var result: [Session] = []
        for marker in markers.sorted(by: { $0.name < $1.name })
        where marker.alive && now.timeIntervalSince(marker.lastSign) < staleAfter {
            let parts = marker.name.split(separator: ".", maxSplits: 1)
            let id = String(parts[0])
            let isSubagent = parts.count == 2
            if let index = result.firstIndex(where: { $0.id == id }) {
                if isSubagent { result[index].subagents += 1 }
            } else {
                result.append(Session(id: id, agent: marker.agent, subagents: isSubagent ? 1 : 0))
            }
        }
        return result
    }

    /// Reads one marker folder. Removes markers of dead processes: nothing will ever clear them otherwise.
    static func readMarkers(_ dir: URL) -> [Marker] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: dir.path) else { return [] }
        return names.filter { !$0.hasPrefix(".") }.compactMap { name in
            let url = dir.appendingPathComponent(name)
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
            var fields: [String: String] = [:]
            for line in text.split(separator: "\n") {
                let pair = line.split(separator: "=", maxSplits: 1).map(String.init)
                if pair.count == 2 { fields[pair[0]] = pair[1] }
            }
            guard let pid = fields["pid"].flatMap({ Int32($0) }), kill(pid, 0) == 0 else {
                try? fm.removeItem(at: url) // agent process is gone
                return Marker(name: name, agent: fields["agent"] ?? "?", alive: false, lastSign: .distantPast)
            }
            let markerDate = modified(url.path) ?? .distantPast
            let transcriptDate = fields["transcript"].flatMap(modified) ?? .distantPast
            return Marker(name: name, agent: fields["agent"] ?? "?", alive: true, lastSign: max(markerDate, transcriptDate))
        }
    }

    /// "Claude 2 (subagents: 3), Codex 1"
    static func summary(_ sessions: [Session]) -> String {
        let names = ["claude": "Claude", "codex": "Codex"]
        return Dictionary(grouping: sessions, by: \.agent)
            .sorted { $0.key < $1.key }
            .map { agent, list in
                let subagents = list.reduce(0) { $0 + $1.subagents }
                return "\(names[agent] ?? agent) \(list.count)" + (subagents > 0 ? L.t(.subagents, subagents) : "")
            }
            .joined(separator: ", ")
    }

    private static func modified(_ path: String) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date
    }
}

/// Calls back when a marker appears in or disappears from the marker folders, so the dot turns yellow and back right
/// away instead of on the next tick. Effect only; what the markers mean is `AgentActivity`.
final class MarkerWatcher {
    private var sources: [DispatchSourceFileSystemObject] = []
    private let onChange: () -> Void

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange
        start()
    }

    /// Creates the folders (the hook may not have run yet) and watches them; a folder removed or renamed is re-created.
    private func start() {
        sources.forEach { $0.cancel() }
        sources = AgentActivity.folders.compactMap { name in
            let url = AgentActivity.stateDir.appendingPathComponent(name)
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            let fd = open(url.path, O_EVTONLY)
            guard fd >= 0 else { return nil }
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .delete, .rename], queue: .main)
            source.setEventHandler { [weak self, weak source] in
                guard let self, let source else { return }
                if !source.data.isDisjoint(with: [.delete, .rename]) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.start() }
                }
                self.onChange()
            }
            source.setCancelHandler { close(fd) }
            source.resume()
            return source
        }
    }

    deinit { sources.forEach { $0.cancel() } }
}

// MARK: - SleepOwner

/// Who wants `disablesleep` on. One rule: it is on exactly while the set of owners is not empty.
enum SleepOwner {
    enum Owner: String {
        /// The «Keep awake with lid closed» menu item.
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

/// «Shut down Mac when agents finish»: a pure state machine. The app feeds it events and runs the effects.
/// Never persisted: a stale «on» must not power the Mac off some other day.
///
///   off ──arm──► waiting ──busy──► busy ──quiet──► quiet(60 s, no window) ──► countdown(60 s, window) ──► shuttingDown
///                                   ▲                     │                        │                     │ forceAt
///                                   └──── busy again ─────┴────────────────────────┘                     ▼ shutdownForce
///   disarm / «Cancel» from anywhere ──► off (+ sleepIfLidClosed if sleep was held)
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
        /// Unchecked in the menu or «Cancel» in the countdown window.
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

/// Installs the hook script from the app bundle and wires it into Claude Code and Codex. Idempotent: runs when either
/// agent toggle is switched on and at every launch once installed, so a newer app brings its newer events and script.
/// Only touches its own entries (backup first); entries from older versions stay valid, the arguments never change meaning.
/// Entries of the hook's LidAwake-era path are rewritten in place to the new path, so no group shifts and Codex trust
/// keys of other hooks stay where they are. `uninstall` (Settings → «Remove hooks») is the way back.
enum AgentSetup {
    private static let home = FileManager.default.homeDirectoryForCurrentUser
    static let hookPath = home.appendingPathComponent(".local/bin/agent-panel-agent-hook").path
    /// Before the rename to Agent Panel (2026-12): its hook, markers and settings entries get migrated here.
    private static let legacyHookPath = home.appendingPathComponent(".local/bin/lidawake-agent-hook").path
    private static let legacyStateDir = home.appendingPathComponent(".local/state/lidawake").path

    /// One hook entry: the argument (agent-hook.sh says what each does) and its matcher. Every entry runs in the
    /// background (`"async": true`) so no agent ever waits for us; the hook orders its own writes by start time.
    /// Claude Code ignores async on Interrupt and Codex on SessionEnd: those stay synchronous whatever the file says.
    struct Hook {
        let arg: String
        /// Claude Code wants `"*"` on tool events; Codex trust (below) is computed for matcher-less groups only.
        var matcher: String? = nil
    }

    /// Both agents document these events (code.claude.com/docs/en/hooks, learn.chatgpt.com/docs/hooks);
    /// Interrupt needs Claude Code 2.1.335+.
    private static let commonEvents: [String: Hook] = [
        "UserPromptSubmit": Hook(arg: "busy"), "Stop": Hook(arg: "idle"), "Interrupt": Hook(arg: "idle"),
        "SessionEnd": Hook(arg: "idle"),
        "SubagentStart": Hook(arg: "subagent-start"), "SubagentStop": Hook(arg: "subagent-stop"),
    ]

    /// «Waits for the user»: a permission dialog or an MCP elicitation is open; anything the agent does next ends it.
    /// Not `Notification/idle_prompt` (comes ~60 s after the turn), not `PermissionDenied` (auto mode only).
    static let claudeEvents = commonEvents.merging([
        "StopFailure": Hook(arg: "idle"),
        "PermissionRequest": Hook(arg: "wait", matcher: "*"),
        "Elicitation": Hook(arg: "wait"),
        "PostToolUse": Hook(arg: "resume", matcher: "*"),
        "PostToolUseFailure": Hook(arg: "resume", matcher: "*"),
        "ElicitationResult": Hook(arg: "resume"),
    ]) { $1 }

    /// Codex shows no hook for its questions to the user or plan approval: those stay grey.
    static let codexEvents = commonEvents.merging([
        "PermissionRequest": Hook(arg: "wait"),
        "PreToolUse": Hook(arg: "resume"),
        "PostToolUse": Hook(arg: "resume"),
    ]) { $1 }

    /// The hook was installed once (by either toggle): its settings entries are there too, maybe of an older set.
    static var isInstalled: Bool { FileManager.default.fileExists(atPath: hookPath) }

    static func run() throws {
        _ = try installHook()
        let claudeDir = home.appendingPathComponent(".claude")
        if FileManager.default.fileExists(atPath: claudeDir.path) {
            _ = try merge(into: claudeDir.appendingPathComponent("settings.json"), events: claudeEvents)
        }
        let codexDir = home.appendingPathComponent(".codex")
        if FileManager.default.fileExists(atPath: codexDir.path) {
            let hooksFile = codexDir.appendingPathComponent("hooks.json")
            _ = try merge(into: hooksFile, events: codexEvents)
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
            "PermissionRequest": "permission_request", "PreToolUse": "pre_tool_use", "PostToolUse": "post_tool_use",
        ]
        var toml = (try? String(contentsOf: config, encoding: .utf8)) ?? ""
        let keyPath = canonicalPath(hooksFile)
        var changed = false
        for (event, label) in labels {
            for (groupIndex, group) in (hooks[event] as? [[String: Any]] ?? []).enumerated() {
                // A matcher changes the hash in ways not verified here; ours never has one.
                guard group["matcher"] == nil else { continue }
                for (handlerIndex, handler) in (group["hooks"] as? [[String: Any]] ?? []).enumerated() {
                    guard let command = handler["command"] as? String, command.hasPrefix(hookPath + " "),
                          Set(handler.keys).isSubset(of: ["type", "command", "async"]),
                          handler["type"] as? String == "command" else { continue }
                    let key = "\(keyPath):\(label):\(groupIndex):\(handlerIndex)"
                    let hash = try codexHookHash(label: label, command: command, async: handler["async"] as? Bool ?? false)
                    if setTrustedHash(&toml, key: key, hash: hash) { changed = true }
                }
            }
        }
        if changed { try toml.write(to: config, atomically: true, encoding: .utf8) }
        return changed
    }

    /// Codex keys by the canonical path (/tmp → /private/tmp), so resolve symlinks the same way.
    private static func canonicalPath(_ url: URL) -> String {
        realpath(url.path, nil).map { defer { free($0) }; return String(cString: $0) } ?? url.path
    }

    /// sha256 of compact, key-sorted JSON of the normalized hook; timeout defaults to 600, session_end and interrupt to 1
    /// (the Codex hooks doc). Verified for user_prompt_submit/stop/session_end only (async false); a wrong hash =
    /// Codex asks «Trust all».
    private static func codexHookHash(label: String, command: String, async: Bool) throws -> String {
        let escaped = try JSONSerialization.data(withJSONObject: [command], options: [.withoutEscapingSlashes])
        let quoted = String(decoding: escaped, as: UTF8.self).dropFirst().dropLast()
        let timeout = label == "session_end" || label == "interrupt" ? 1 : 600
        let json = "{\"event_name\":\"\(label)\",\"hooks\":[{\"async\":\(async),\"command\":\(quoted),\"timeout\":\(timeout),\"type\":\"command\"}]}"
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
            throw NSError(domain: "AgentPanel", code: 1, userInfo: [NSLocalizedDescriptionKey: L.t(.errNoHookScript)])
        }
        let data = try Data(contentsOf: source)
        if FileManager.default.contents(atPath: hookPath) == data { return false }
        let target = URL(fileURLWithPath: hookPath)
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: target, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: hookPath)
        return true
    }

    /// Rewrites legacy-path entries to `hookPath` and marks our existing entries `"async": true` (both in place), then appends
    /// `{"matcher"?,"hooks":[{"type":"command","command":"<hook> <arg>","async":true}]}` to each event that lacks that
    /// command; keeps everything else. Appending, never inserting, keeps the group indices of existing entries, so Codex
    /// trust keys of other hooks don't move.
    /// Note: JSONSerialization does not keep key order, so a rewritten file comes out sorted.
    private static func merge(into url: URL, events: [String: Hook]) throws -> Bool {
        var root: [String: Any] = [:]
        if let data = FileManager.default.contents(atPath: url.path), !data.isEmpty {
            guard let parsed = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw NSError(domain: "AgentPanel", code: 2, userInfo: [NSLocalizedDescriptionKey: L.t(.errNotJSON, url.path)])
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
        for event in hooks.keys.sorted() {
            guard let groups = hooks[event] as? [[String: Any]], let updated = makeAsync(groups) else { continue }
            hooks[event] = updated
            changed = true
        }
        for (event, hook) in events.sorted(by: { $0.key < $1.key }) {
            let command = "\(hookPath) \(hook.arg)"
            var groups = hooks[event] as? [[String: Any]] ?? []
            let present = groups.contains { group in
                (group["hooks"] as? [[String: Any]] ?? []).contains { $0["command"] as? String == command }
            }
            guard !present else { continue }
            let handler: [String: Any] = ["type": "command", "command": command, "async": true]
            var group: [String: Any] = ["hooks": [handler]]
            if let matcher = hook.matcher { group["matcher"] = matcher }
            groups.append(group)
            hooks[event] = groups
            changed = true
        }
        guard changed else { return false }
        root["hooks"] = hooks
        try write(root, to: url)
        return true
    }

    /// Backs the file up as `*.agent-panel-backup` (if there is one), then writes the JSON.
    private static func write(_ root: [String: Any], to url: URL) throws {
        try backUp(url)
        var data = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        data.append(0x0A)
        try data.write(to: url, options: .atomic)
    }

    private static func backUp(_ url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let backup = url.appendingPathExtension("agent-panel-backup")
        try? FileManager.default.removeItem(at: backup)
        try FileManager.default.copyItem(at: url, to: backup)
    }

    /// One event's groups with our handlers switched to `"async": true` in place (entries from before 2026-12 ran
    /// synchronously). nil = nothing to change.
    private static func makeAsync(_ groups: [[String: Any]]) -> [[String: Any]]? {
        var found = false
        let result = groups.map { group -> [String: Any] in
            guard let handlers = group["hooks"] as? [[String: Any]] else { return group }
            var group = group
            group["hooks"] = handlers.map { handler -> [String: Any] in
                guard let command = handler["command"] as? String, command.hasPrefix(hookPath + " "),
                      handler["async"] as? Bool != true else { return handler }
                found = true
                var handler = handler
                handler["async"] = true
                return handler
            }
            return group
        }
        return found ? result : nil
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

    // MARK: Removal

    /// Same folder as `AgentActivity.stateDir`.
    private static let stateDir = home.appendingPathComponent(".local/state/agent-panel").path
    private static let claudeSettings = home.appendingPathComponent(".claude/settings.json")
    private static let codexHooks = home.appendingPathComponent(".codex/hooks.json")
    private static let codexConfig = home.appendingPathComponent(".codex/config.toml")

    /// Agents whose settings hold at least one entry of ours, in display order. A file that can't be read counts as none.
    static func installedIn() -> [String] {
        [("Claude Code", claudeSettings), ("Codex", codexHooks)].compactMap { name, url in
            guard let data = FileManager.default.contents(atPath: url.path),
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  removingOurs(root) != nil else { return nil }
            return name
        }
    }

    /// The opposite of `run`: our entries out of both agents (backup first, foreign entries and other keys kept), our Codex
    /// trust out of config.toml, the hook script and the marker folder deleted. Idempotent. Root rights are not touched.
    /// After this `isInstalled` is false, so a launch doesn't bring the hooks back; switching either agent toggle on does.
    static func uninstall() throws {
        let fm = FileManager.default
        if let root = try readObject(claudeSettings), let removal = removingOurs(root) {
            try write(removal.root, to: claudeSettings)
        }
        if let root = try readObject(codexHooks), let removal = removingOurs(root) {
            let keyPath = canonicalPath(codexHooks)
            try write(removal.root, to: codexHooks)
            if let toml = try? String(contentsOf: codexConfig, encoding: .utf8),
               let updated = untrust(toml, keyPath: keyPath, removal: removal) {
                try backUp(codexConfig)
                try updated.write(to: codexConfig, atomically: true, encoding: .utf8)
            }
        }
        for path in [hookPath, stateDir] where fm.fileExists(atPath: path) {
            try fm.removeItem(atPath: path)
        }
    }

    /// nil = no file (nothing to remove from); a file that isn't a JSON object is an error, like in `merge`.
    private static func readObject(_ url: URL) throws -> [String: Any]? {
        guard let data = FileManager.default.contents(atPath: url.path), !data.isEmpty else { return nil }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "AgentPanel", code: 2, userInfo: [NSLocalizedDescriptionKey: L.t(.errNotJSON, url.path)])
        }
        return root
    }

    /// Where a handler sits in a hooks file: Codex keys its trust by this.
    struct Position: Hashable {
        let event: String
        let group: Int
        let handler: Int
    }

    /// A hooks file without our handlers, and what happened to every handler's position.
    struct Removal {
        let root: [String: Any]
        let removed: Set<Position>
        /// Foreign handlers that moved up because a handler or group of ours before them went away.
        let moved: [Position: Position]
    }

    private static func isOurs(_ handler: [String: Any]) -> Bool {
        guard let command = handler["command"] as? String else { return false }
        return command.hasPrefix(hookPath + " ") || command.hasPrefix(legacyHookPath + " ")
    }

    /// Pure. Drops our handlers; a group or an event array left empty by that goes too, and so does `hooks` itself.
    /// Everything else stays as it is. nil = no handler of ours.
    static func removingOurs(_ root: [String: Any]) -> Removal? {
        guard var hooks = root["hooks"] as? [String: Any] else { return nil }
        var removed = Set<Position>()
        var moved: [Position: Position] = [:]
        for event in hooks.keys.sorted() {
            guard let groups = hooks[event] as? [[String: Any]] else { continue }
            var kept: [[String: Any]] = []
            var touched = false
            for (groupIndex, group) in groups.enumerated() {
                guard let handlers = group["hooks"] as? [[String: Any]] else { kept.append(group); continue }
                let foreign = handlers.enumerated().filter { !isOurs($0.element) }
                for (handlerIndex, handler) in handlers.enumerated() where isOurs(handler) {
                    removed.insert(Position(event: event, group: groupIndex, handler: handlerIndex))
                }
                if foreign.count < handlers.count { touched = true }
                if foreign.isEmpty && !handlers.isEmpty { continue }
                for (newIndex, (oldIndex, _)) in foreign.enumerated() {
                    let from = Position(event: event, group: groupIndex, handler: oldIndex)
                    let to = Position(event: event, group: kept.count, handler: newIndex)
                    if from != to { moved[from] = to }
                }
                var group = group
                group["hooks"] = foreign.map(\.element)
                kept.append(group)
            }
            guard touched else { continue }
            hooks[event] = kept.isEmpty ? nil : kept
        }
        guard !removed.isEmpty else { return nil }
        var root = root
        root["hooks"] = hooks.isEmpty ? nil : hooks
        return Removal(root: root, removed: removed, moved: moved)
    }

    /// Pure, line-level like `setTrustedHash`. Drops the trust sections of our removed handlers and re-keys those of moved
    /// foreign ones: the hash is of the handler itself, only the key holds its position, so a moved hook stays trusted.
    /// A leftover section already sitting at a new key is dropped (TOML forbids a table twice). nil = nothing to change.
    static func untrust(_ toml: String, keyPath: String, removal: Removal) -> String? {
        func key(_ p: Position) -> String { "\(keyPath):\(codexLabel(p.event)):\(p.group):\(p.handler)" }
        func header(_ key: String) -> String { "[hooks.state.\"\(key)\"]" }
        let drop = Set(removal.removed.map(key))
        let renames = Dictionary(uniqueKeysWithValues: removal.moved.map { (key($0.key), key($0.value)) })
        let targets = Set(renames.values)

        let lines = toml.components(separatedBy: "\n")
        var out: [String] = []
        var changed = false
        var i = 0
        while i < lines.count {
            let line = lines[i].trimmingCharacters(in: .whitespaces)
            guard line.hasPrefix("[hooks.state.\""), line.hasSuffix("\"]") else { out.append(lines[i]); i += 1; continue }
            let sectionKey = String(line.dropFirst("[hooks.state.\"".count).dropLast(2))
            if let renamed = renames[sectionKey] {
                out.append(header(renamed))
                changed = true
                i += 1
            } else if drop.contains(sectionKey) || targets.contains(sectionKey) {
                // The section runs to the next table; blank lines before it stay as separators.
                var end = i + 1
                while end < lines.count, !lines[end].trimmingCharacters(in: .whitespaces).hasPrefix("[") { end += 1 }
                while end > i + 1, lines[end - 1].trimmingCharacters(in: .whitespaces).isEmpty { end -= 1 }
                if out.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { out.removeLast() }
                changed = true
                i = end
            } else {
                out.append(lines[i])
                i += 1
            }
        }
        return changed ? out.joined(separator: "\n") : nil
    }

    /// "UserPromptSubmit" → "user_prompt_submit", Codex's name for the event in trust keys.
    static func codexLabel(_ event: String) -> String {
        event.reduce(into: "") { label, char in
            if char.isUppercase && !label.isEmpty { label += "_" }
            label += char.lowercased()
        }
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
        let prompt = L.t(.rootPrompt).replacingOccurrences(of: "\"", with: "'")
        let source = "do shell script \"\(shell)\" with prompt \"\(prompt)\" with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&error)
        try? FileManager.default.removeItem(at: temp)
        guard let error else { return .success(()) }
        if (error[NSAppleScript.errorNumber] as? Int) == -128 { return .failure(.cancelled) }
        return .failure(.failed(error[NSAppleScript.errorMessage] as? String ?? "\(error)"))
    }
}

// MARK: - Icons

/// The menu bar icon: a laptop with corner badges — cup top-left (idle), sun top-right (lid), agent dot bottom-right —
/// and a power sign in the middle of its screen (shut down after agents). Pure drawing: state in, image out.
///
/// Not a template image: the yellow dot must stay yellow. So the monochrome part is drawn in an explicit ink colour
/// taken from the status button's appearance, and the app redraws when that appearance changes.
enum Icons {
    struct State: Hashable {
        var lidAwake = false
        var idleAwake = false
        var shutdownArmed = false
        var dot: AgentActivity.Dot = .none
    }

    private struct Key: Hashable {
        let state: State
        let dark: Bool
    }

    private static var cache: [Key: NSImage] = [:]

    static let canvas = NSSize(width: 22, height: 16)
    /// Every corner badge is fitted by its ink (not the symbol's padding) into a square this big…
    static let badgeSide: CGFloat = 6
    /// …this far in from both edges of the canvas…
    static let badgeInset: CGFloat = 0.5
    /// …over a round hole in the laptop this much wider on each side.
    static let holeMargin: CGFloat = 1.2
    /// `laptopcomputer` at 12 pt: its screen spans 2.4…10.0 pt from the bottom of the symbol's box.
    static let laptopScreenMidY: CGFloat = (2.4 + 10.0) / 2

    static let workingColor = NSColor(white: 0.55, alpha: 1)
    static let waitingColor = NSColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1)

    static func image(_ state: State, appearance: NSAppearance) -> NSImage {
        let key = Key(state: state, dark: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
        if let cached = cache[key] { return cached }
        let image = make(state, ink: key.dark ? .white : .black)
        cache[key] = image
        return image
    }

    static func make(_ state: State, ink: NSColor) -> NSImage {
        NSImage(size: canvas, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext,
                  let laptop = symbol("laptopcomputer", pointSize: 12, weight: .regular) else { return false }
            let corner = { (x: CGFloat, y: CGFloat) in NSRect(x: x, y: y, width: badgeSide, height: badgeSide) }
            let topLeft = corner(rect.minX + badgeInset, rect.maxY - badgeSide - badgeInset)
            let topRight = corner(rect.maxX - badgeSide - badgeInset, rect.maxY - badgeSide - badgeInset)
            let bottomRight = corner(rect.maxX - badgeSide - badgeInset, rect.minY + badgeInset)
            let dotColor: NSColor? = switch state.dot {
            case .none: nil
            case .working: workingColor
            case .waiting: waitingColor
            }

            // Monochrome part in its own layer: drawn black, holes punched, then recoloured to `ink` in one pass.
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            let laptopOrigin = NSPoint(x: rect.midX - laptop.size.width / 2, y: rect.midY - laptop.size.height / 2)
            laptop.draw(at: laptopOrigin, from: .zero, operation: .sourceOver, fraction: 1)
            // All holes first: a later hole must not bite into an earlier badge.
            if state.lidAwake { punchHole(around: topRight) }
            if state.idleAwake { punchHole(around: topLeft) }
            if dotColor != nil { punchHole(around: bottomRight) }
            if state.lidAwake, let sun = badge("sun.max.fill") { drawFitted(sun, in: topRight) }
            if state.idleAwake, let cup = badge("cup.and.saucer.fill") { drawFitted(cup, in: topLeft) }
            // Inside the empty screen: no hole needed.
            if state.shutdownArmed, let power = symbol("power", pointSize: 5, weight: .heavy) {
                power.draw(at: NSPoint(x: rect.midX - power.size.width / 2,
                                       y: laptopOrigin.y + laptopScreenMidY - power.size.height / 2),
                           from: .zero, operation: .sourceOver, fraction: 1)
            }
            ink.setFill()
            rect.fill(using: .sourceIn)
            context.endTransparencyLayer()

            if let dotColor {
                dotColor.setFill()
                NSBezierPath(ovalIn: bottomRight).fill()
            }
            return true
        }
    }

    /// A badge symbol with the box of its visible ink, measured once: symbols carry uneven transparent margins.
    private static var badges: [String: (image: NSImage, ink: NSRect)] = [:]

    private static func badge(_ name: String) -> (image: NSImage, ink: NSRect)? {
        if let cached = badges[name] { return cached }
        guard let image = symbol(name, pointSize: 12, weight: .bold), let ink = inkBounds(image) else { return nil }
        badges[name] = (image, ink)
        return (image, ink)
    }

    /// Scales the symbol so its ink fits `box` (by the longer side) and centres the ink in it.
    private static func drawFitted(_ badge: (image: NSImage, ink: NSRect), in box: NSRect) {
        let scale = box.width / max(badge.ink.width, badge.ink.height)
        let origin = NSPoint(x: box.midX - (badge.ink.midX * scale), y: box.midY - (badge.ink.midY * scale))
        badge.image.draw(in: NSRect(origin: origin, size: NSSize(width: badge.image.size.width * scale,
                                                                 height: badge.image.size.height * scale)),
                         from: .zero, operation: .sourceOver, fraction: 1)
    }

    /// Bounding box of pixels with alpha > 0.3, rendered at 40× so the box is accurate to 1/40 pt.
    private static func inkBounds(_ image: NSImage) -> NSRect? {
        let scale: CGFloat = 40
        let width = Int(image.size.width * scale), height = Int(image.size.height * scale)
        guard width > 0, height > 0,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        image.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.restoreGraphicsState()
        var minX = width, maxX = -1, minY = height, maxY = -1
        for y in 0..<height {
            for x in 0..<width where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.3 {
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= 0 else { return nil }
        // Bitmap rows go top-down.
        return NSRect(x: CGFloat(minX) / scale, y: CGFloat(height - 1 - maxY) / scale,
                      width: CGFloat(maxX - minX + 1) / scale, height: CGFloat(maxY - minY + 1) / scale)
    }

    /// Punch a hole in the laptop outline so the badge reads clearly.
    private static func punchHole(around box: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setBlendMode(.destinationOut)
        NSColor.black.setFill()
        NSBezierPath(ovalIn: box.insetBy(dx: -holeMargin, dy: -holeMargin)).fill()
        context.restoreGState()
    }

    private static func symbol(_ name: String, pointSize: CGFloat, weight: NSFont.Weight) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: pointSize, weight: weight))
    }
}

// MARK: - Settings window

/// «Settings…»: which providers' limits to show, the two app toggles, the language, the agent hooks. A view only: draws
/// `State`, reports clicks as `Action`, the app decides what they do. «Remove hooks» is confirmed here, so `.removeHooks`
/// means «agreed». Every text is set in `update`, so a language switch redraws the open window.
final class SettingsWindow: NSObject {
    struct Provider: Equatable {
        let id: String
        let name: String
        var on: Bool
    }

    struct State: Equatable {
        var providers: [Provider] = []
        var agentStatus = false
        var loginItem = false
        var language: Language = .ru
        /// Agents whose settings hold our hook entries.
        var hooksIn: [String] = []
    }

    enum Action {
        case toggleProvider(String)
        case toggleAgentStatus
        case toggleLoginItem
        case setLanguage(Language)
        case removeHooks
    }

    static func hooksText(_ agents: [String]) -> String {
        agents.isEmpty ? L.t(.hooksNone) : L.t(.hooksIn, agents.joined(separator: ", "))
    }

    private let onAction: (Action) -> Void
    private var window: NSWindow?
    private var providerBoxes: [String: NSButton] = [:]
    private var agentStatusBox: NSButton!
    private var loginBox: NSButton!
    private var providersHeader: NSTextField!
    private var languageHeader: NSTextField!
    private var languagePopup: NSPopUpButton!
    private var hooksHeader: NSTextField!
    private var hooksLabel: NSTextField!
    private var removeButton: NSButton!

    init(onAction: @escaping (Action) -> Void) {
        self.onAction = onAction
    }

    var isVisible: Bool { window?.isVisible ?? false }

    /// Brings the one window to the front; built on first use.
    func show(_ state: State) {
        let window = self.window ?? make(state)
        let firstTime = self.window == nil
        self.window = window
        update(state)
        NSApp.activate(ignoringOtherApps: true)
        if firstTime { window.center() }
        window.makeKeyAndOrderFront(nil)
    }

    func update(_ state: State) {
        guard let window else { return }
        window.title = L.t(.settingsTitle)
        providersHeader.stringValue = L.t(.providersHeader)
        for provider in state.providers { providerBoxes[provider.id]?.state = provider.on ? .on : .off }
        agentStatusBox.title = L.t(.agentStatus)
        agentStatusBox.state = state.agentStatus ? .on : .off
        loginBox.title = L.t(.launchAtLogin)
        loginBox.state = state.loginItem ? .on : .off
        languageHeader.stringValue = L.t(.languageHeader)
        for (item, language) in zip(languagePopup.itemArray, Language.allCases) {
            item.title = L.t(language == .ru ? .languageRu : .languageEn)
        }
        languagePopup.selectItem(at: Language.allCases.firstIndex(of: state.language) ?? 0)
        hooksHeader.stringValue = L.t(.hooksHeader)
        hooksLabel.stringValue = Self.hooksText(state.hooksIn)
        removeButton.title = L.t(.removeHooks)
        removeButton.isEnabled = !state.hooksIn.isEmpty
        window.layoutIfNeeded()
    }

    private static let width: CGFloat = 340
    private static let inset: CGFloat = 20

    /// Same build as the countdown panel: one vertical stack of system controls.
    private func make(_ state: State) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Self.width, height: 10),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false

        func header(_ text: String) -> NSTextField {
            let label = NSTextField(labelWithString: text)
            label.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
            return label
        }
        func checkbox(_ title: String, _ action: Selector) -> NSButton {
            NSButton(checkboxWithTitle: title, target: self, action: action)
        }
        func separator() -> NSBox {
            let box = NSBox()
            box.boxType = .separator
            return box
        }

        providersHeader = header("")
        let boxes = state.providers.map { provider -> NSButton in
            let box = checkbox(provider.name, #selector(providerClicked(_:)))
            box.identifier = NSUserInterfaceItemIdentifier(provider.id)
            providerBoxes[provider.id] = box
            return box
        }
        agentStatusBox = checkbox("", #selector(agentStatusClicked))
        loginBox = checkbox("", #selector(loginClicked))
        languageHeader = header("")
        languagePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        languagePopup.addItems(withTitles: Language.allCases.map(\.rawValue))
        languagePopup.target = self
        languagePopup.action = #selector(languageChosen)
        hooksHeader = header("")
        hooksLabel = NSTextField(wrappingLabelWithString: "")
        hooksLabel.textColor = .secondaryLabelColor
        removeButton = NSButton(title: "", target: self, action: #selector(removeClicked))
        let separators = [separator(), separator(), separator()]

        let views: [NSView] = [providersHeader] + boxes
            + [separators[0], agentStatusBox, loginBox, separators[1], languageHeader, languagePopup, separators[2],
               hooksHeader, hooksLabel, removeButton]
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 18, left: Self.inset, bottom: 20, right: Self.inset)
        stack.setCustomSpacing(8, after: providersHeader)
        stack.setCustomSpacing(8, after: hooksHeader)
        stack.setCustomSpacing(8, after: languageHeader)
        stack.setCustomSpacing(12, after: hooksLabel)
        for view: NSView in [boxes.last ?? providersHeader!, loginBox!, languagePopup!] { stack.setCustomSpacing(14, after: view) }
        for box in separators { stack.setCustomSpacing(14, after: box) }
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        window.contentView = content
        content.addSubview(stack)
        let inner = Self.width - 2 * Self.inset
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            stack.widthAnchor.constraint(equalToConstant: Self.width),
            hooksLabel.widthAnchor.constraint(equalToConstant: inner),
        ] + separators.map { $0.widthAnchor.constraint(equalToConstant: inner) })
        hooksLabel.preferredMaxLayoutWidth = inner
        window.layoutIfNeeded()
        return window
    }

    @objc private func providerClicked(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue else { return }
        onAction(.toggleProvider(id))
    }

    @objc private func agentStatusClicked() { onAction(.toggleAgentStatus) }
    @objc private func loginClicked() { onAction(.toggleLoginItem) }

    @objc private func languageChosen() {
        let index = languagePopup.indexOfSelectedItem
        guard Language.allCases.indices.contains(index) else { return }
        onAction(.setLanguage(Language.allCases[index]))
    }

    @objc private func removeClicked() {
        guard let window else { return }
        let alert = NSAlert()
        alert.messageText = L.t(.removeHooksTitle)
        alert.informativeText = L.t(.removeHooksText)
        alert.addButton(withTitle: L.t(.remove)).hasDestructiveAction = true
        alert.addButton(withTitle: L.t(.cancel))
        alert.beginSheetModal(for: window) { [weak self] response in
            if response == .alertFirstButtonReturn { self?.onAction(.removeHooks) }
        }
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
    // Titles come from `applyMenuTitles`, again on every language switch.
    private let toggleItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
    private let idleItem = NSMenuItem(title: "", action: #selector(toggleIdle), keyEquivalent: "")
    private let agentsItem = NSMenuItem(title: "", action: #selector(toggleAgents), keyEquivalent: "")
    private let settingsItem = NSMenuItem(title: "", action: #selector(openSettings), keyEquivalent: ",")
    private let quitItem = NSMenuItem(title: "", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    private lazy var settings = SettingsWindow { [weak self] action in self?.settingsAction(action) }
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
    private var countdownWindow: (timer: Timer, panel: NSPanel, title: NSTextField, label: NSTextField, cancel: NSButton)?
    private var agents = AgentActivity.Snapshot()
    /// «Agent status in icon». Hooks are needed while this or the shutdown mode is on.
    private static let agentStatusKey = "agentStatusInIcon"
    private var agentStatusOn: Bool {
        get { UserDefaults.standard.bool(forKey: Self.agentStatusKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.agentStatusKey) }
    }
    /// Agents are read (and the dot drawn) only while something needs them.
    private var watchesAgents: Bool { agentStatusOn || shutdown != .off }
    private var markerWatcher: MarkerWatcher?
    private var agentsRefreshPending = false
    private var appearanceObservation: NSKeyValueObservation?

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
        // First launch with this setting: on if the hooks are already there (installed earlier by the shutdown mode).
        if UserDefaults.standard.object(forKey: Self.agentStatusKey) == nil { agentStatusOn = AgentSetup.isInstalled }
        // An app update may bring new hook events or a fixed script; quiet: nothing was asked for right now.
        if AgentSetup.isInstalled { try? AgentSetup.run() }
        buildMenu()
        item.menu = menu
        // Not a template image (the dot has a colour): redraw in the new ink when the menu bar turns light/dark.
        appearanceObservation = item.button?.observe(\.effectiveAppearance) { [weak self] _, _ in
            DispatchQueue.main.async { self?.render() }
        }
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
        settingsItem.target = self
        menu.addItem(statusLine)
        errorLine.target = self
        menu.addItem(errorLine)
        menu.addItem(toggleItem)
        menu.addItem(idleItem)
        menu.addItem(agentsItem)
        menu.addItem(limitsAnchor)
        menu.addItem(.separator())
        menu.addItem(settingsItem)
        quitItem.target = NSApp
        menu.addItem(quitItem)
        applyMenuTitles()
    }

    private func applyMenuTitles() {
        toggleItem.title = L.t(.menuLid)
        idleItem.title = L.t(.menuIdle)
        agentsItem.title = L.t(.menuShutdown)
        settingsItem.title = L.t(.menuSettings)
        quitItem.title = L.t(.menuQuit)
    }

    /// Everything on screen is redrawn in the new language; nothing needs a restart.
    private func setLanguage(_ language: Language) {
        Language.current = language
        applyMenuTitles()
        rebuildLimits()
        syncCountdownWindow()
    }

    // MARK: Actions

    func menuWillOpen(_ menu: NSMenu) {
        awake = PowerManagement.isSleepDisabled() ?? false
        agents = watchesAgents ? AgentActivity.snapshot(now: Date()) : .init()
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
            presentGeneric(L.t(.failIdle), L.t(.failIdleDetails))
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

    /// The dot only: no root rights needed, the shutdown mode stays as it is.
    private func toggleAgentStatus() {
        if agentStatusOn {
            agentStatusOn = false
        } else {
            guard setUpAgents() else { return }
            agentStatusOn = true
        }
        tick()
    }

    /// A burst of marker changes (subagents, parallel tools) becomes one refresh.
    private func agentsChanged() {
        guard watchesAgents, !agentsRefreshPending else { return }
        agentsRefreshPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.agentsRefreshPending = false
            self?.tick()
        }
    }

    /// Wires the hooks (and Codex trust) before arming; silent unless it fails.
    private func setUpAgents() -> Bool {
        do {
            try AgentSetup.run()
            return true
        } catch {
            presentGeneric(L.t(.failAgents), error.localizedDescription)
            return false
        }
    }

    private func toggleLoginItem() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            presentGeneric(L.t(.failLoginItem), error.localizedDescription)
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
        if watchesAgents && markerWatcher == nil {
            markerWatcher = MarkerWatcher { [weak self] in self?.agentsChanged() }
        }
        agents = watchesAgents ? AgentActivity.snapshot(now: Date()) : .init()
        send(.tick(busy: agents.isBusy, now: Date()))
        render()
    }

    /// Draws state only: no pmset writes, no transitions. Safe from menuWillOpen.
    private func render() {
        let idle = IdleSleepAssertion.isHeld
        let manual = owners.contains(.manual)
        let button = statusItem?.button
        // `agents` is empty while not watched, so the dot is gone with the toggle off.
        let dot = agentStatusOn ? agents.dot : .none
        if let button {
            button.image = Icons.image(
                .init(lidAwake: awake, idleAwake: idle, shutdownArmed: shutdown != .off, dot: dot),
                appearance: button.effectiveAppearance
            )
        }
        var lines = [awake ? L.t(.tipLidAwake) : L.t(.tipLidSleeps)]
        if idle { lines.append(L.t(.tipIdle)) }
        if shutdown != .off { lines.append(armedText) }
        if agentStatusOn { lines.append(agents.isBusy ? L.t(.tipAgents, agents.summary) : L.t(.tipNoAgents)) }
        button?.toolTip = lines.joined(separator: "\n")
        statusLine.title = L.t(.nowPrefix, shutdown != .off ? armedText : awake || idle ? L.t(.nowAwake) : L.t(.nowNormal))
        toggleItem.state = manual ? .on : .off
        idleItem.state = idle ? .on : .off
        agentsItem.state = shutdown != .off ? .on : .off
        errorLine.isHidden = backgroundError == nil
        errorLine.isEnabled = backgroundError.map { if case .notPermitted = $0 { return true } else { return false } } ?? false
        errorLine.title = backgroundError.map(Self.errorText) ?? ""
        if settings.isVisible { settings.update(settingsState) }
    }

    private var armedText: String {
        switch shutdown {
        case .off, .waiting: return L.t(.armedWaiting)
        case .busy: return L.t(.armedBusy, agents.summary)
        case .quiet(let until): return L.t(.armedQuiet, Self.secondsLeft(until))
        case .countdown: return L.t(.armedCountdown)
        case .shuttingDown: return L.t(.armedShuttingDown)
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

    // MARK: Settings

    @objc private func openSettings() {
        settings.show(settingsState)
    }

    /// Reads the hooks files: only while the window shows.
    private var settingsState: SettingsWindow.State {
        let added = Set(addedProviders.map(\.id))
        return SettingsWindow.State(
            providers: UsageLimits.providers.map { .init(id: $0.id, name: $0.name, on: added.contains($0.id)) },
            agentStatus: agentStatusOn,
            loginItem: SMAppService.mainApp.status == .enabled,
            language: Language.current,
            hooksIn: AgentSetup.installedIn()
        )
    }

    private func settingsAction(_ action: SettingsWindow.Action) {
        switch action {
        case .toggleProvider(let id): toggleProvider(id)
        case .toggleAgentStatus: toggleAgentStatus()
        case .toggleLoginItem: toggleLoginItem()
        case .setLanguage(let language): setLanguage(language)
        case .removeHooks: removeHooks()
        }
        render()
    }

    /// Both users of the hooks go off first, so nothing re-creates the marker folder; root rights stay.
    /// `AgentSetup.isInstalled` is false afterwards: a launch leaves the hooks alone, either toggle puts them back.
    private func removeHooks() {
        readSleep()
        send(.disarm)
        agentStatusOn = false
        markerWatcher = nil
        agents = .init()
        do {
            try AgentSetup.uninstall()
        } catch {
            presentGeneric(L.t(.failRemoveHooks), error.localizedDescription)
        }
        tick()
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
            let (panel, title, label, cancel) = makeCountdownPanel()
            let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.countdownTick() }
            RunLoop.main.add(timer, forMode: .common)
            countdownWindow = (timer, panel, title, label, cancel)
            NSApp.activate(ignoringOtherApps: true)
            panel.center()
            panel.makeKeyAndOrderFront(nil)
        }
        countdownWindow?.title.stringValue = L.t(.countdownTitle)
        countdownWindow?.label.stringValue = L.t(.countdownText, Self.secondsLeft(deadline))
        countdownWindow?.cancel.title = L.t(.cancel)
    }

    /// Own small panel, not NSAlert: a non-modal NSAlert is never laid out and shows stray buttons and a cut text.
    private func makeCountdownPanel() -> (NSPanel, NSTextField, NSTextField, NSButton) {
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 10),
                            styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = "Agent Panel"
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false

        let title = NSTextField(labelWithString: L.t(.countdownTitle))
        title.font = .boldSystemFont(ofSize: NSFont.systemFontSize + 1)
        let label = NSTextField(wrappingLabelWithString: "")
        label.preferredMaxLayoutWidth = 340
        let cancel = NSButton(title: L.t(.cancel), target: self, action: #selector(cancelShutdownClicked))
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
        label.stringValue = L.t(.countdownText, Int(AgentShutdown.countdownSeconds))
        panel.layoutIfNeeded()
        return (panel, title, label, cancel)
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

    /// Limits section: header + indented rows per added provider. Which ones — the settings window.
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
        // No providers: no section, and no second separator next to the one above «Settings…».
        limitsAnchor.isHidden = added.isEmpty

        var index = menu.index(of: limitsAnchor)
        for item in limitItems {
            index += 1
            menu.insertItem(item, at: index)
        }
    }

    private func toggleProvider(_ id: String) {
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
            presentGeneric(L.t(.failTerminal), error.localizedDescription)
        }
    }

    // MARK: Errors

    /// The one channel for root results. A click (`interactive`) gets a window — for missing rights «Allow…»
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
        case .notPermitted: return L.t(.rootMissing)
        case .failed(let details): return L.t(.rootSudoError, details)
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
            alert.messageText = L.t(.rootTitle)
            alert.informativeText = L.t(.rootText)
            alert.addButton(withTitle: L.t(.rootAllow))
            alert.addButton(withTitle: L.t(.rootNotNow))
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            switch Root.install() {
            case .success:
                retry?()
            case .failure(.cancelled):
                break
            case .failure(.failed(let details)):
                presentGeneric(L.t(.failGrant), details)
            }
        case .failed(let details):
            presentGeneric(L.t(.failCommand), details)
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
