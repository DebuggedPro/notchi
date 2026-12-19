import AppKit
import ApplicationServices
import Foundation

/// Discovers concise “what’s happening now” targets across local AI sessions,
/// Accessibility windows, and (opt-in) browser AI tabs — without prompting for
/// permissions on launch.
@MainActor
final class ActiveConversationsMonitor {
    static let browserTabsDefaultsKey = "notchi.browserTabsEnabled"

    unowned let model: AppModel
    private var timer: Timer?
    private var inFlight = false
    private let queue = DispatchQueue(label: "com.notchi.active.conversations", qos: .utility)

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.scan() }
        }
        scan()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    /// Immediate refresh after the user toggles Browser Tabs or grants Accessibility.
    func scanNow() {
        scan()
    }

    private func scan() {
        guard !inFlight else { return }
        inFlight = true

        // Silent trust check only — never prompt from the background scanner.
        let hasAccessibility = AXIsProcessTrusted()
        let browserTabsEnabled = UserDefaults.standard.bool(forKey: Self.browserTabsDefaultsKey)
        let guiApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }

        queue.async { [weak self] in
            // Source A — local filesystem / loopback only (zero permission popups).
            var local: [ActiveConversation] = []
            local.append(contentsOf: LocalConversationProbe.ollamaModels())
            local.append(contentsOf: LocalConversationProbe.claudeSessions())
            local.append(contentsOf: LocalConversationProbe.codexSessions())
            local.append(contentsOf: LocalConversationProbe.cursorWorkspaces(guiApps: guiApps))

            DispatchQueue.main.async {
                guard let self else { return }
                var conversations = local
                // Source B/C — AX + AppleScript stay on main (UI-adjacent APIs).
                if hasAccessibility {
                    conversations.append(contentsOf: AXWindowProbe.windows(from: guiApps))
                }
                if browserTabsEnabled {
                    conversations.append(contentsOf: BrowserTabProbe.aiAndActiveTabs(guiApps: guiApps))
                }

                var seen = Set<String>()
                var unique: [ActiveConversation] = []
                for item in conversations.sorted(by: Self.rank) {
                    if seen.insert(item.id).inserted {
                        unique.append(item)
                    }
                }

                self.inFlight = false
                self.model.accessibilityGranted = hasAccessibility
                self.model.browserTabsEnabled = browserTabsEnabled
                self.model.activeConversations = Array(unique.prefix(10))
            }
        }
    }

    private static func rank(_ lhs: ActiveConversation, _ rhs: ActiveConversation) -> Bool {
        let leftScore = sourcePriority(lhs.sourceKind) + badgePriority(lhs.statusBadge)
        let rightScore = sourcePriority(rhs.sourceKind) + badgePriority(rhs.statusBadge)
        if leftScore != rightScore { return leftScore > rightScore }
        let leftDate = lhs.lastActivityAt ?? .distantPast
        let rightDate = rhs.lastActivityAt ?? .distantPast
        if leftDate != rightDate { return leftDate > rightDate }
        return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
    }

    private static func sourcePriority(_ kind: ConversationSourceKind) -> Double {
        switch kind {
        case .browserTab: return 50
        case .axWindow: return 40
        case .ollamaModel: return 35
        case .localSession: return 30
        case .runningApp: return 10
        }
    }

    private static func badgePriority(_ badge: String) -> Double {
        switch badge.lowercased() {
        case "streaming": return 8
        case "live": return 6
        case "active": return 4
        case "recent": return 2
        default: return 0
        }
    }
}

// MARK: - Local zero-permission probes

private enum LocalConversationProbe {
    static func ollamaModels() -> [ActiveConversation] {
        let models = OllamaLocalAPI.activeModels(timeout: 0.8)
        return models.map { model in
            ActiveConversation(
                id: "ollama:\(model.name)",
                appName: "Ollama",
                bundleIdentifier: "com.electron.ollama",
                pid: nil,
                title: model.name,
                summary: "Loaded in memory · \(model.sizeLabel)",
                statusBadge: "Live",
                sourceKind: .ollamaModel,
                windowTitleMatch: nil,
                browserAppName: nil,
                browserWindowIndex: nil,
                browserTabIndex: nil,
                deepLinkURL: nil,
                lastActivityAt: Date()
            )
        }
    }

    static func claudeSessions() -> [ActiveConversation] {
        let home = NSHomeDirectory()
        let root = URL(fileURLWithPath: "\(home)/.claude/projects")
        let files = newestJSONLFiles(in: root, limit: 3, maxAgeHours: 24)
        return files.compactMap { file in
            let project = projectName(fromClaudePath: file.url)
            let snippet = latestSnippet(from: file.url) ?? "Recent Claude session"
            let title = project.isEmpty ? truncate(snippet, 48) : project
            let summary = project.isEmpty
                ? "Claude · Local session"
                : "Claude · \(truncate(snippet, 42))"
            return ActiveConversation(
                id: "local:claude:\(file.url.lastPathComponent)",
                appName: "Claude",
                bundleIdentifier: "com.anthropic.claudefordesktop",
                pid: nil,
                title: title,
                summary: summary,
                statusBadge: ageBadge(file.modified),
                sourceKind: .localSession,
                windowTitleMatch: nil,
                browserAppName: nil,
                browserWindowIndex: nil,
                browserTabIndex: nil,
                deepLinkURL: nil,
                lastActivityAt: file.modified
            )
        }
    }

    static func codexSessions() -> [ActiveConversation] {
        let home = NSHomeDirectory()
        let root = URL(fileURLWithPath: "\(home)/.codex/sessions")
        let files = newestJSONLFiles(in: root, limit: 2, maxAgeHours: 24)
        return files.compactMap { file in
            let snippet = latestSnippet(from: file.url) ?? "Recent Codex task"
            return ActiveConversation(
                id: "local:codex:\(file.url.lastPathComponent)",
                appName: "Codex",
                bundleIdentifier: nil,
                pid: nil,
                title: truncate(snippet, 48),
                summary: "Codex · Local session",
                statusBadge: ageBadge(file.modified),
                sourceKind: .localSession,
                windowTitleMatch: nil,
                browserAppName: nil,
                browserWindowIndex: nil,
                browserTabIndex: nil,
                deepLinkURL: nil,
                lastActivityAt: file.modified
            )
        }
    }

    static func cursorWorkspaces(guiApps: [NSRunningApplication]) -> [ActiveConversation] {
        let cursorRunning = guiApps.contains { app in
            let name = (app.localizedName ?? "").lowercased()
            let bundle = (app.bundleIdentifier ?? "").lowercased()
            return name.contains("cursor") || bundle.contains("cursor") || bundle.contains("todesktop")
        }
        guard cursorRunning else { return [] }

        let names = CursorWorkspaceProbe.recentWorkspaceNames(limit: 2)
        let cursorApp = guiApps.first { app in
            let name = (app.localizedName ?? "").lowercased()
            let bundle = (app.bundleIdentifier ?? "").lowercased()
            return name.contains("cursor") || bundle.contains("cursor") || bundle.contains("todesktop")
        }
        return names.enumerated().map { index, name in
            ActiveConversation(
                id: "local:cursor:\(name.lowercased())",
                appName: "Cursor",
                bundleIdentifier: cursorApp?.bundleIdentifier ?? "com.todesktop.230313mzl4w4u92",
                pid: cursorApp?.processIdentifier,
                title: name,
                summary: "Cursor · Workspace",
                statusBadge: index == 0 ? "Active" : "Recent",
                sourceKind: .localSession,
                windowTitleMatch: nil,
                browserAppName: nil,
                browserWindowIndex: nil,
                browserTabIndex: nil,
                deepLinkURL: nil,
                lastActivityAt: Date().addingTimeInterval(Double(-index * 60))
            )
        }
    }

    private struct JSONLFile {
        var url: URL
        var modified: Date
    }

    private static func newestJSONLFiles(in root: URL, limit: Int, maxAgeHours: Double) -> [JSONLFile] {
        guard FileManager.default.fileExists(atPath: root.path) else { return [] }
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isRegularFileKey]
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles]
        ) else { return [] }

        let cutoff = Date().addingTimeInterval(-maxAgeHours * 3600)
        var found: [JSONLFile] = []
        var scanned = 0
        for case let url as URL in enumerator {
            scanned += 1
            if scanned > 250 { break }
            let ext = url.pathExtension.lowercased()
            guard ext == "jsonl" || ext == "json" else { continue }
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            guard modified >= cutoff else { continue }
            found.append(JSONLFile(url: url, modified: modified))
        }
        return found.sorted { $0.modified > $1.modified }.prefix(limit).map { $0 }
    }

    private static func projectName(fromClaudePath url: URL) -> String {
        // ~/.claude/projects/<encoded-path>/….jsonl
        var current = url.deletingLastPathComponent()
        let projectsRoot = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".claude/projects")
        while current.path.hasPrefix(projectsRoot.path), current.path != projectsRoot.path {
            let leaf = current.lastPathComponent
            if leaf.contains("-") || leaf.contains("/") || leaf.count > 2 {
                let decoded = leaf
                    .replacingOccurrences(of: "-", with: "/")
                    .split(separator: "/")
                    .last
                    .map(String.init) ?? leaf
                let cleaned = decoded
                    .replacingOccurrences(of: "%20", with: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty, cleaned != "projects" {
                    return cleaned
                }
            }
            current = current.deletingLastPathComponent()
        }
        return ""
    }

    private static func latestSnippet(from url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        let size = handle.seekToEndOfFile()
        let start = size > 80_000 ? size - 80_000 : 0
        try? handle.seek(toOffset: start)
        let blob = String(data: handle.readDataToEndOfFile(), encoding: .utf8) ?? ""
        for line in blob.split(separator: "\n").reversed() {
            guard let data = String(line).data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) else { continue }
            if let text = extractText(json), text.count > 4 {
                return truncate(text.replacingOccurrences(of: "\n", with: " "), 55)
            }
        }
        return nil
    }

    private static func extractText(_ value: Any) -> String? {
        if let dictionary = value as? [String: Any] {
            for key in ["text", "content", "message", "title", "prompt", "input"] {
                if let text = dictionary[key] as? String, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return text
                }
                if let parts = dictionary[key] as? [[String: Any]] {
                    let joined = parts.compactMap { $0["text"] as? String }.joined(separator: " ")
                    if !joined.isEmpty { return joined }
                }
            }
            for child in dictionary.values {
                if let found = extractText(child) { return found }
            }
        } else if let list = value as? [Any] {
            for child in list {
                if let found = extractText(child) { return found }
            }
        }
        return nil
    }

    private static func ageBadge(_ date: Date) -> String {
        let age = Date().timeIntervalSince(date)
        if age < 120 { return "Live" }
        if age < 900 { return "Active" }
        return "Recent"
    }

    private static func truncate(_ text: String, _ limit: Int) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > limit else { return trimmed }
        return String(trimmed.prefix(limit - 1)) + "…"
    }
}

private enum CursorWorkspaceProbe {
    static func recentWorkspaceNames(limit: Int) -> [String] {
        let home = NSHomeDirectory()
        var names: [String] = []
        let storage = URL(fileURLWithPath: "\(home)/Library/Application Support/Cursor/User/globalStorage/storage.json")
        if let data = try? Data(contentsOf: storage),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            names.append(contentsOf: extractPaths(from: json))
        }

        let workspaceRoot = URL(fileURLWithPath: "\(home)/Library/Application Support/Cursor/User/workspaceStorage")
        if names.count < limit, FileManager.default.fileExists(atPath: workspaceRoot.path) {
            let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isDirectoryKey]
            if let items = try? FileManager.default.contentsOfDirectory(
                at: workspaceRoot,
                includingPropertiesForKeys: Array(keys),
                options: [.skipsHiddenFiles]
            ) {
                let sorted = items.compactMap { url -> (URL, Date)? in
                    let values = try? url.resourceValues(forKeys: keys)
                    guard values?.isDirectory == true else { return nil }
                    return (url, values?.contentModificationDate ?? .distantPast)
                }
                .sorted { $0.1 > $1.1 }
                .prefix(6)

                for (folder, _) in sorted {
                    let workspaceJSON = folder.appendingPathComponent("workspace.json")
                    if let data = try? Data(contentsOf: workspaceJSON),
                       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                        names.append(contentsOf: extractPaths(from: json))
                    }
                }
            }
        }

        var unique: [String] = []
        var seen = Set<String>()
        for name in names {
            let cleaned = displayFolderName(name)
            let key = cleaned.lowercased()
            guard !cleaned.isEmpty, seen.insert(key).inserted else { continue }
            unique.append(cleaned)
            if unique.count >= limit { break }
        }
        return unique
    }

    private static func extractPaths(from json: [String: Any]) -> [String] {
        var paths: [String] = []
        let interestingKeys = [
            "backupWorkspaces", "profileAssociations", "windowsState",
            "openedPathsList", "folder", "workspace", "folderUri", "configPath"
        ]
        for key in interestingKeys {
            if let value = json[key] {
                collectStrings(value, into: &paths)
            }
        }
        // Fallback: scan top-level string values that look like file URIs / paths.
        collectStrings(json, into: &paths)
        return paths
    }

    private static func collectStrings(_ value: Any, into paths: inout [String]) {
        if let text = value as? String {
            if text.contains("file:") || text.hasPrefix("/") || text.contains("Users/") {
                paths.append(text)
            }
            return
        }
        if let dictionary = value as? [String: Any] {
            for child in dictionary.values {
                collectStrings(child, into: &paths)
            }
        } else if let list = value as? [Any] {
            for child in list {
                collectStrings(child, into: &paths)
            }
        }
    }

    private static func displayFolderName(_ raw: String) -> String {
        var text = raw
        if text.hasPrefix("file://") {
            text = String(text.dropFirst("file://".count))
            text = text.removingPercentEncoding ?? text
        }
        // Strip trailing workspace file.
        if text.hasSuffix(".code-workspace") {
            text = URL(fileURLWithPath: text).deletingPathExtension().lastPathComponent
            return text
        }
        let url = URL(fileURLWithPath: text)
        let leaf = url.lastPathComponent
        if leaf.isEmpty || leaf == "/" { return "" }
        return leaf
    }
}

// MARK: - Accessibility window probe (silent)

private enum AXWindowProbe {
    private static let highValueNames: Set<String> = [
        "grok", "grok bot", "claude", "chatgpt", "cursor", "visual studio code",
        "google chrome", "arc", "safari", "brave browser", "slack", "discord",
        "terminal", "iterm2", "iterm", "warp", "xcode", "figma", "linear", "notion", "mail"
    ]

    static func windows(from guiApps: [NSRunningApplication]) -> [ActiveConversation] {
        guard AXIsProcessTrusted() else { return [] }
        var results: [ActiveConversation] = []
        for app in guiApps {
            let name = app.localizedName ?? ""
            let lower = name.lowercased()
            guard highValueNames.contains(where: { lower == $0 || lower.contains($0) }) else { continue }
            // Skip pure browsers here when we only want titled content windows —
            // still include them so Chrome/Safari project windows show without AppleScript.
            let element = AXUIElementCreateApplication(app.processIdentifier)
            var windowsObj: AnyObject?
            guard AXUIElementCopyAttributeValue(element, kAXWindowsAttribute as CFString, &windowsObj) == .success,
                  let windows = windowsObj as? [AXUIElement] else { continue }

            for (index, window) in windows.enumerated() {
                var titleObj: AnyObject?
                guard AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleObj) == .success,
                      let title = titleObj as? String else { continue }
                let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }

                var focusedObj: AnyObject?
                var isFocused = false
                if AXUIElementCopyAttributeValue(window, kAXFocusedAttribute as CFString, &focusedObj) == .success,
                   let focused = focusedObj as? Bool {
                    isFocused = focused
                }
                var mainObj: AnyObject?
                var isMain = false
                if AXUIElementCopyAttributeValue(window, kAXMainAttribute as CFString, &mainObj) == .success,
                   let main = mainObj as? Bool {
                    isMain = main
                }

                let cleanTitle = stripAppSuffix(trimmed, appName: name)
                let badge = isFocused || isMain ? "Live" : "Active"
                let summary = isFocused || isMain ? "\(name) · Active window" : "\(name) · Window"
                results.append(ActiveConversation(
                    id: "ax:\(app.processIdentifier):\(index):\(stableHash(trimmed))",
                    appName: name,
                    bundleIdentifier: app.bundleIdentifier,
                    pid: app.processIdentifier,
                    title: cleanTitle,
                    summary: summary,
                    statusBadge: badge,
                    sourceKind: .axWindow,
                    windowTitleMatch: trimmed,
                    browserAppName: nil,
                    browserWindowIndex: nil,
                    browserTabIndex: nil,
                    deepLinkURL: nil,
                    lastActivityAt: Date()
                ))
            }
        }
        return results
    }

    private static func stripAppSuffix(_ title: String, appName: String) -> String {
        var result = title
        let suffixes = [
            " - \(appName)",
            " — \(appName)",
            " – \(appName)",
            " | \(appName)",
            " - Google Chrome",
            " — Google Chrome",
            " - Arc",
            " — Arc",
            " - Brave Browser",
            " - Safari",
            " — Cursor",
            " - Cursor",
            " — Claude",
            " - Claude",
            " — ChatGPT",
            " - ChatGPT",
            " — Visual Studio Code",
            " - Visual Studio Code",
            " — Code",
            " - Code"
        ]
        for suffix in suffixes {
            if result.hasSuffix(suffix) {
                result = String(result.dropLast(suffix.count))
            }
        }
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? title : result
    }

    private static func stableHash(_ text: String) -> String {
        var hasher = Hasher()
        hasher.combine(text)
        return String(abs(hasher.finalize()), radix: 16)
    }
}

// MARK: - Opt-in browser tab probe (AppleScript)

private enum BrowserTabProbe {
    private static let supportedBrowsers: [(name: String, needles: [String])] = [
        ("Google Chrome", ["google chrome", "com.google.chrome"]),
        ("Arc", ["arc", "company.thebrowser.browser"]),
        ("Brave Browser", ["brave", "com.brave.browser"]),
        ("Safari", ["safari", "com.apple.safari"])
    ]

    private static let aiDomains = [
        "grok.com",
        "x.com/i/grok",
        "chatgpt.com",
        "chat.openai.com",
        "claude.ai",
        "gemini.google.com",
        "perplexity.ai",
        "cursor.com/agents",
        "aistudio.google.com"
    ]

    static func aiAndActiveTabs(guiApps: [NSRunningApplication]) -> [ActiveConversation] {
        var results: [ActiveConversation] = []
        for browser in supportedBrowsers {
            let running = guiApps.first { app in
                let haystack = [
                    (app.localizedName ?? "").lowercased(),
                    (app.bundleIdentifier ?? "").lowercased()
                ].joined(separator: " ")
                return browser.needles.contains { haystack.contains($0) }
            }
            guard let running else { continue }
            let tabs = fetchTabs(browserName: browser.name)
            for tab in tabs {
                let isAI = aiDomains.contains { tab.url.lowercased().contains($0) }
                let isActive = tab.isActive
                guard isAI || isActive else { continue }
                let host = URL(string: tab.url)?.host?.replacingOccurrences(of: "www.", with: "") ?? browser.name
                let title = tab.title.trimmingCharacters(in: .whitespacesAndNewlines)
                let displayTitle = title.isEmpty ? host : truncate(title, 48)
                let summary: String
                let badge: String
                if isAI && isActive {
                    summary = "\(browser.name) · Active AI tab"
                    badge = "Live"
                } else if isAI {
                    summary = "\(browser.name) · \(host)"
                    badge = "Active"
                } else {
                    summary = "\(browser.name) · Active tab"
                    badge = "Live"
                }
                results.append(ActiveConversation(
                    id: "tab:\(browser.name.lowercased()):\(tab.windowIndex):\(tab.tabIndex)",
                    appName: aiAppName(for: tab.url) ?? browser.name,
                    bundleIdentifier: running.bundleIdentifier,
                    pid: running.processIdentifier,
                    title: displayTitle,
                    summary: summary,
                    statusBadge: badge,
                    sourceKind: .browserTab,
                    windowTitleMatch: nil,
                    browserAppName: browser.name,
                    browserWindowIndex: tab.windowIndex,
                    browserTabIndex: tab.tabIndex,
                    deepLinkURL: tab.url,
                    lastActivityAt: Date()
                ))
            }
        }
        return results
    }

    private struct BrowserTab {
        var windowIndex: Int
        var tabIndex: Int
        var title: String
        var url: String
        var isActive: Bool
    }

    private static func fetchTabs(browserName: String) -> [BrowserTab] {
        let script: String
        if browserName == "Safari" {
            script = """
            set output to ""
            tell application "Safari"
              set winIndex to 1
              repeat with w in windows
                try
                  set tabIndex to 1
                  set activeIdx to index of current tab of w
                  repeat with t in tabs of w
                    set output to output & winIndex & tab & tabIndex & tab & (name of t) & tab & (URL of t) & tab & activeIdx & linefeed
                    set tabIndex to tabIndex + 1
                  end repeat
                end try
                set winIndex to winIndex + 1
              end repeat
            end tell
            return output
            """
        } else {
            script = """
            set output to ""
            tell application "\(browserName)"
              set winIndex to 1
              repeat with w in windows
                try
                  set tabIndex to 1
                  set activeIdx to active tab index of w
                  repeat with t in tabs of w
                    set output to output & winIndex & tab & tabIndex & tab & (title of t) & tab & (URL of t) & tab & activeIdx & linefeed
                    set tabIndex to tabIndex + 1
                  end repeat
                end try
                set winIndex to winIndex + 1
              end repeat
            end tell
            return output
            """
        }

        var error: NSDictionary?
        guard let appleScript = NSAppleScript(source: script) else { return [] }
        let result = appleScript.executeAndReturnError(&error)
        guard error == nil, let raw = result.stringValue, !raw.isEmpty else { return [] }

        var tabs: [BrowserTab] = []
        for line in raw.split(separator: "\n") {
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 5,
                  let win = Int(parts[0]),
                  let tab = Int(parts[1]),
                  let activeIdx = Int(parts[4]) else { continue }
            tabs.append(BrowserTab(
                windowIndex: win,
                tabIndex: tab,
                title: parts[2],
                url: parts[3],
                isActive: tab == activeIdx
            ))
        }
        return tabs
    }

    private static func aiAppName(for url: String) -> String? {
        let lower = url.lowercased()
        if lower.contains("grok.com") || lower.contains("x.com/i/grok") { return "Grok" }
        if lower.contains("chatgpt.com") || lower.contains("chat.openai.com") { return "ChatGPT" }
        if lower.contains("claude.ai") { return "Claude" }
        if lower.contains("gemini.google.com") || lower.contains("aistudio.google.com") { return "Gemini" }
        if lower.contains("perplexity.ai") { return "Perplexity" }
        if lower.contains("cursor.com/agents") { return "Cursor" }
        return nil
    }

    private static func truncate(_ text: String, _ limit: Int) -> String {
        guard text.count > limit else { return text }
        return String(text.prefix(limit - 1)) + "…"
    }
}

// MARK: - Deep jump helpers

enum ConversationJumper {
    @MainActor
    static func open(_ conversation: ActiveConversation) {
        switch conversation.sourceKind {
        case .browserTab:
            openBrowserTab(conversation)
        case .axWindow:
            openAXWindow(conversation)
        case .localSession, .ollamaModel, .runningApp:
            activateApp(conversation)
        }
    }

    @MainActor
    private static func openBrowserTab(_ conversation: ActiveConversation) {
        guard let browser = conversation.browserAppName,
              let windowIndex = conversation.browserWindowIndex,
              let tabIndex = conversation.browserTabIndex else {
            if let urlString = conversation.deepLinkURL, let url = URL(string: urlString) {
                NSWorkspace.shared.open(url)
            } else {
                activateApp(conversation)
            }
            return
        }

        let script: String
        if browser == "Safari" {
            script = """
            tell application "Safari"
              try
                tell window \(windowIndex)
                  set current tab to tab \(tabIndex)
                end tell
                set index of window \(windowIndex) to 1
                activate
              on error
                activate
              end try
            end tell
            """
        } else {
            script = """
            tell application "\(browser)"
              try
                set active tab index of window \(windowIndex) to \(tabIndex)
                set index of window \(windowIndex) to 1
                activate
              on error
                activate
              end try
            end tell
            """
        }

        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
        }
        if error != nil {
            if let urlString = conversation.deepLinkURL, let url = URL(string: urlString) {
                NSWorkspace.shared.open(url)
            } else {
                activateApp(conversation)
            }
        }
    }

    @MainActor
    private static func openAXWindow(_ conversation: ActiveConversation) {
        activateApp(conversation)
        guard AXIsProcessTrusted(),
              let pid = conversation.pid,
              let match = conversation.windowTitleMatch,
              !match.isEmpty else { return }

        let appElement = AXUIElementCreateApplication(pid)
        var windowsObj: AnyObject?
        guard AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsObj) == .success,
              let windows = windowsObj as? [AXUIElement] else { return }

        for window in windows {
            var titleObj: AnyObject?
            guard AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleObj) == .success,
                  let title = titleObj as? String,
                  title == match else { continue }
            AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
            break
        }
    }

    @MainActor
    private static func activateApp(_ conversation: ActiveConversation) {
        let pid = conversation.pid.map { Int($0) }
        AppIconLookup.activate(bundleIdentifier: conversation.bundleIdentifier, pid: pid)
        if conversation.bundleIdentifier == nil, conversation.pid == nil {
            // Best-effort launch by localized name for local session fallbacks.
            let apps = NSWorkspace.shared.runningApplications
            if let app = apps.first(where: {
                ($0.localizedName ?? "").localizedCaseInsensitiveCompare(conversation.appName) == .orderedSame
            }) {
                app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
            } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: guessedBundle(for: conversation.appName) ?? "") {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private static func guessedBundle(for appName: String) -> String? {
        switch appName.lowercased() {
        case "cursor": return "com.todesktop.230313mzl4w4u92"
        case "claude": return "com.anthropic.claudefordesktop"
        case "chatgpt": return "com.openai.chat"
        case "grok", "grok bot": return "ai.x.grok"
        case "ollama": return "com.electron.ollama"
        case "terminal": return "com.apple.Terminal"
        case "google chrome": return "com.google.Chrome"
        case "safari": return "com.apple.Safari"
        case "arc": return "company.thebrowser.Browser"
        case "brave browser": return "com.brave.Browser"
        default: return nil
        }
    }
}

// MARK: - Ollama timeout helper

extension OllamaLocalAPI {
    static func activeModels(timeout: TimeInterval) -> [OllamaModelInfo] {
        guard let url = URL(string: "http://127.0.0.1:11434/api/ps") else { return [] }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "GET"
        let semaphore = DispatchSemaphore(value: 0)
        var models: [OllamaModelInfo] = []
        let task = URLSession.shared.dataTask(with: request) { data, _, _ in
            defer { semaphore.signal() }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = json["models"] as? [[String: Any]] else { return }
            for item in list {
                let name = (item["name"] as? String) ?? (item["model"] as? String) ?? ""
                guard !name.isEmpty else { continue }
                let size = (item["size"] as? NSNumber)?.int64Value
                    ?? (item["size_vram"] as? NSNumber)?.int64Value
                    ?? 0
                models.append(OllamaModelInfo(name: name, sizeBytes: size))
            }
        }
        task.resume()
        _ = semaphore.wait(timeout: .now() + timeout + 0.05)
        return models
    }
}
