import AppKit
import Darwin
import Foundation

@MainActor
final class ActivityCenter {
    unowned let model: AppModel
    private var timer: Timer?

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tickTimers()
                // AI / coding detection is owned by AIAgentsMonitor; keep pills in sync.
                self?.rebuild()
            }
        }
        rebuild()
    }

    func stop() { timer?.invalidate() }

    func addTimer(minutes: Int) {
        let length = TimeInterval(max(1, minutes) * 60)
        model.timers.append(CountdownTimer(id: UUID(), end: Date().addingTimeInterval(length), length: length, firing: false))
        rebuild()
    }

    func dismiss(_ id: UUID) {
        model.timers.removeAll { $0.id == id }
        rebuild()
    }

    func open(_ pillID: String) {
        if pillID == "music" {
            model.openNotchTab(.media)
            openSourceApp()
            return
        }
        if pillID.hasPrefix("timer") {
            model.openNotchTab(.activity)
            return
        }
        if pillID == "airpods" {
            model.openSettingsInNotch(page: .accessories)
            return
        }
        if pillID == "portal" {
            model.openNotchTab(.portal)
            return
        }
        if pillID.hasPrefix("code-") || pillID.hasPrefix("ai-") {
            model.openNotchTab(.ai)
            let name = pillID.hasPrefix("code-") ? String(pillID.dropFirst(5)) : String(pillID.dropFirst(3))
            if let agent = model.aiAgents.first(where: { $0.id == name || $0.name.localizedCaseInsensitiveContains(name) }) {
                AppIconLookup.activate(bundleIdentifier: agent.bundleIdentifier, pid: nil)
            } else if let app = NSWorkspace.shared.runningApplications.first(where: { ($0.localizedName ?? "").localizedCaseInsensitiveContains(name) }) {
                app.activate()
            }
        }
    }

    func rebuild() {
        var pills: [LivePill] = []
        if model.hasTrack {
            pills.append(LivePill(id: "music", symbol: "music.note", title: model.title, detail: model.artist, progress: model.duration > 0 ? model.position / model.duration : nil))
        }
        let now = Date()
        for countdown in model.timers {
            let remaining = countdown.remaining(at: now)
            pills.append(LivePill(
                id: "timer-\(countdown.id.uuidString)",
                symbol: "timer",
                title: countdown.firing ? "Timer" : TimeFormat.clock(remaining),
                detail: countdown.firing ? "Done" : "Timer",
                progress: countdown.progress(at: now)
            ))
        }
        if let name = model.airpodsName, model.settings.data.showAirPods {
            pills.append(LivePill(id: "airpods", symbol: "airpodspro", title: name, detail: model.airpods?.summary ?? "Connected", progress: nil))
        }
        if model.portalProgress != nil || model.portalConnected {
            let showFile = model.portalProgress != nil || (model.portalRecentTransferUntil.map { $0 > now } ?? false)
            let peerTitle = model.portalPeerName.isEmpty ? "iPhone" : model.portalPeerName
            let displayTitle: String
            if showFile && !model.portalFileName.isEmpty {
                displayTitle = FriendlyName.format(model.portalFileName)
            } else {
                displayTitle = peerTitle
            }
            let displayDetail: String
            if let prog = model.portalProgress {
                displayDetail = "\(Int(prog * 100))%"
            } else if showFile {
                displayDetail = "Received"
            } else {
                displayDetail = "Connected"
            }
            pills.append(LivePill(
                id: "portal",
                symbol: "iphone",
                title: displayTitle,
                detail: displayDetail,
                progress: model.portalProgress
            ))
        }
        for agent in model.aiAgents where agent.working {
            let detail: String
            if agent.tokenTelemetryAvailable, let total = agent.totalTokens {
                detail = AIAgentStatus.formatTokens(total)
            } else {
                detail = agent.state
            }
            pills.append(LivePill(id: "ai-\(agent.id)", symbol: agent.symbol, title: agent.name, detail: detail, progress: nil))
        }
        if model.cpuSpike, let top = model.topCPUApps.first {
            pills.append(LivePill(
                id: "cpu-top",
                symbol: "flame.fill",
                title: top.name,
                detail: String(format: "%.0f%%", top.cpuPercent),
                progress: min(1, top.cpuPercent / 100)
            ))
        }
        if let next = model.todayOverview.nextMeeting {
            let minutes = Int(next.start.timeIntervalSinceNow / 60)
            if minutes <= 45 {
                pills.append(LivePill(
                    id: "meeting-next",
                    symbol: "calendar",
                    title: next.title,
                    detail: minutes <= 0 ? "Now" : "In \(minutes)m",
                    progress: nil
                ))
            }
        }
        model.pills = pills
        model.rebuildActivityFeed()
    }

    private func tickTimers() {
        let now = Date()
        var changed = false
        for index in model.timers.indices {
            let remaining = model.timers[index].remaining(at: now)
            if remaining <= 0 && !model.timers[index].firing {
                model.timers[index].firing = true
                changed = true
                Haptics.play(.hard)
                model.showHUD(.message("Timer done"))
                model.islandExpanded = true
            } else if model.timers[index].firing {
                Haptics.play(model.settings.data.haptic)
            }
        }
        if changed { rebuild() }
    }

    private func openSourceApp() {
        let names: [String]
        switch model.sourceKey {
        case "spotify": names = ["Spotify"]
        case "music": names = ["Music"]
        case "tidal": names = ["TIDAL", "Tidal"]
        default: names = ["Safari", "Google Chrome", "Arc", "Firefox"]
        }
        if let app = NSWorkspace.shared.runningApplications.first(where: { app in
            names.contains { (app.localizedName ?? "").localizedCaseInsensitiveContains($0) }
        }) {
            app.activate()
        }
    }
}

struct ListedProcess {
    var id: String
    var name: String
}

enum ProcessList {
    static func matches() -> [ListedProcess] {
        let count = 4096
        var pids = [pid_t](repeating: 0, count: count)
        // PROC_ALL_PIDS is 1 in <sys/proc_info.h>. The numeric value is used so the
        // call does not depend on that macro being imported into Swift.
        let bytes = proc_listpids(1, 0, &pids, Int32(count * MemoryLayout<pid_t>.size))
        let available = max(0, Int(bytes) / MemoryLayout<pid_t>.size)
        var found: [ListedProcess] = []
        for index in 0..<available {
            let pid = pids[index]
            if pid == 0 { continue }
            var path = [CChar](repeating: 0, count: 1024)
            let length = proc_pidpath(pid, &path, UInt32(path.count))
            if length <= 0 { continue }
            let full = String(cString: path)
            let base = URL(fileURLWithPath: full).lastPathComponent.lowercased()
            if base == "claude" || full.contains("/.claude/") {
                found.append(ListedProcess(id: "claude", name: "Claude Code"))
            } else if base == "codex" || full.contains("/.codex/") {
                found.append(ListedProcess(id: "codex", name: "Codex"))
            }
        }
        var unique: [ListedProcess] = []
        for item in found where !unique.contains(where: { $0.id == item.id }) {
            unique.append(item)
        }
        return unique
    }
}

enum SessionTails {
    static func latestUsage(for id: String) -> (tokens: Int, detail: String, activeRecently: Bool) {
        let roots: [String]
        if id == "claude" {
            roots = ["\(NSHomeDirectory())/.claude/projects", "\(NSHomeDirectory())/.claude"]
        } else {
            roots = ["\(NSHomeDirectory())/.codex/sessions", "\(NSHomeDirectory())/.codex"]
        }
        let found = newestJSONL(in: roots)
        guard let found else { return (0, "Idle", false) }
        let file = found.0
        let activeRecently = Date().timeIntervalSince(found.1) < 120
        let text = tail(file)
        var tokens = 0
        var detail = "Working"
        for line in text.split(separator: "\n").reversed() {
            guard let data = String(line).data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) else { continue }
            if let usage = findUsage(json) {
                tokens = usage
                break
            }
        }
        if let snippet = lastText(in: text), !snippet.isEmpty {
            detail = snippet
        }
        return (tokens, detail, activeRecently)
    }

    private static func newestJSONL(in roots: [String]) -> (URL, Date)? {
        var best: (URL, Date)?
        for root in roots {
            guard let enumerator = FileManager.default.enumerator(at: URL(fileURLWithPath: root), includingPropertiesForKeys: [.contentModificationDateKey]) else { continue }
            for case let url as URL in enumerator {
                if url.pathExtension.lowercased() != "jsonl" { continue }
                let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                if best == nil || date > best!.1 { best = (url, date) }
            }
        }
        return best
    }

    private static func tail(_ url: URL) -> String {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return "" }
        defer { try? handle.close() }
        let size = handle.seekToEndOfFile()
        let start = size > 80_000 ? size - 80_000 : 0
        try? handle.seek(toOffset: start)
        let data = handle.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func findUsage(_ value: Any) -> Int? {
        if let dictionary = value as? [String: Any] {
            let input = dictionary["input_tokens"] as? Int ?? (dictionary["input_tokens"] as? NSNumber)?.intValue
            let output = dictionary["output_tokens"] as? Int ?? (dictionary["output_tokens"] as? NSNumber)?.intValue
            if let input, let output { return input + output }
            for child in dictionary.values {
                if let found = findUsage(child) { return found }
            }
        } else if let list = value as? [Any] {
            for child in list {
                if let found = findUsage(child) { return found }
            }
        }
        return nil
    }

    private static func lastText(in blob: String) -> String? {
        for line in blob.split(separator: "\n").reversed() {
            guard let data = String(line).data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) else { continue }
            if let text = findString(json, key: "text"), text.count > 8 {
                return String(text.prefix(80))
            }
        }
        return nil
    }

    private static func findString(_ value: Any, key: String) -> String? {
        if let dictionary = value as? [String: Any] {
            if let text = dictionary[key] as? String, !text.isEmpty { return text }
            for child in dictionary.values {
                if let found = findString(child, key: key) { return found }
            }
        }
        return nil
    }
}
