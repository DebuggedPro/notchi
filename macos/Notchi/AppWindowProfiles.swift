import AppKit
import ApplicationServices
import Foundation

// MARK: - Window / profile discovery for the CPU App Inspector

/// Lists open windows / browser profiles for a selected app, and closes one without quitting others.
/// Accessibility uses silent `AXIsProcessTrusted()` only — never prompts on its own.
/// Browser AppleScript runs only when `notchi.browserTabsEnabled` is already true.
enum AppWindowProfileService {
    private static let browserCatalog: [(name: String, needles: [String])] = [
        ("Google Chrome", ["google chrome", "com.google.chrome"]),
        ("Brave Browser", ["brave", "com.brave.browser"]),
        ("Microsoft Edge", ["microsoft edge", "com.microsoft.edgemac"]),
        ("Arc", ["arc", "company.thebrowser.browser"]),
        ("Safari", ["safari", "com.apple.safari"])
    ]

    /// Snapshot open windows / profiles for one tracked app family.
    static func profiles(
        for app: TopCPUApp,
        browserTabsEnabled: Bool
    ) -> [AppWindowProfile] {
        let browser = matchedBrowser(name: app.name, bundleIdentifier: app.bundleIdentifier)
        if let browser, browserTabsEnabled {
            let scripted = browserWindows(browserName: browser, pid: pid_t(app.primaryPID))
            if !scripted.isEmpty { return scripted }
        }

        guard AXIsProcessTrusted() else { return [] }
        return axWindows(
            pid: pid_t(app.primaryPID),
            appName: app.name,
            browserAppName: browser,
            chromeProfiles: browser == "Google Chrome" ? chromeProfileNames() : [:]
        )
    }

    static func matchedBrowser(name: String, bundleIdentifier: String?) -> String? {
        let haystack = [name, bundleIdentifier ?? ""].joined(separator: " ").lowercased()
        return browserCatalog.first(where: { entry in
            entry.needles.contains { haystack.contains($0) }
        })?.name
    }

    // MARK: Focus / Close

    @MainActor
    static func focus(_ profile: AppWindowProfile) {
        if let running = NSRunningApplication(processIdentifier: profile.pid) {
            running.activate(options: [.activateIgnoringOtherApps])
        }
        switch profile.source {
        case .browserScript:
            guard let browser = profile.browserAppName else { return }
            let script: String
            if browser == "Safari" {
                script = """
                tell application "Safari"
                  try
                    set index of window \(profile.windowIndex + 1) to 1
                    activate
                  end try
                end tell
                """
            } else {
                script = """
                tell application "\(browser)"
                  try
                    set index of window \(profile.windowIndex + 1) to 1
                    activate
                  end try
                end tell
                """
            }
            runAppleScript(script)
        case .axWindow:
            guard AXIsProcessTrusted() else { return }
            raiseAXWindow(pid: profile.pid, titleMatch: profile.windowTitleMatch, index: profile.windowIndex)
        }
    }

    @MainActor
    @discardableResult
    static func close(_ profile: AppWindowProfile) -> Bool {
        switch profile.source {
        case .browserScript:
            guard let browser = profile.browserAppName else { return closeViaAX(profile) }
            let script: String
            if browser == "Safari" {
                script = """
                tell application "Safari"
                  try
                    close window \(profile.windowIndex + 1)
                  end try
                end tell
                """
            } else {
                script = """
                tell application "\(browser)"
                  try
                    close window \(profile.windowIndex + 1)
                  end try
                end tell
                """
            }
            let ok = runAppleScript(script)
            return ok || closeViaAX(profile)
        case .axWindow:
            return closeViaAX(profile)
        }
    }

    // MARK: Browser AppleScript

    private static func browserWindows(browserName: String, pid: pid_t) -> [AppWindowProfile] {
        let chromeProfiles = browserName == "Google Chrome" ? chromeProfileNames() : [:]
        let script: String
        if browserName == "Safari" {
            script = """
            set output to ""
            tell application "Safari"
              set winIndex to 0
              repeat with w in windows
                try
                  set tabCount to count of tabs of w
                  set tabTitle to name of current tab of w
                  set output to output & winIndex & tab & tabCount & tab & tabTitle & linefeed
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
              set winIndex to 0
              repeat with w in windows
                try
                  set tabCount to count of tabs of w
                  set tabTitle to title of active tab of w
                  set winName to name of w
                  set output to output & winIndex & tab & tabCount & tab & tabTitle & tab & winName & linefeed
                end try
                set winIndex to winIndex + 1
              end repeat
            end tell
            return output
            """
        }

        guard let raw = runAppleScriptReturning(script), !raw.isEmpty else { return [] }
        var results: [AppWindowProfile] = []
        for line in raw.split(separator: "\n") {
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 3, let index = Int(parts[0]), let tabs = Int(parts[1]) else { continue }
            let tabTitle = parts[2].trimmingCharacters(in: .whitespacesAndNewlines)
            let windowName = parts.count > 3 ? parts[3] : tabTitle
            let profileName = inferProfileName(
                windowTitle: windowName,
                browserName: browserName,
                chromeProfiles: chromeProfiles
            )
            let display: String
            if let profileName, !profileName.isEmpty {
                let shortTab = tabTitle.isEmpty ? "Window" : truncate(tabTitle, 36)
                display = "\(profileName) — \(shortTab) · \(tabs) tab\(tabs == 1 ? "" : "s")"
            } else {
                let shortTab = tabTitle.isEmpty ? "Window \(index + 1)" : truncate(tabTitle, 42)
                display = "\(shortTab) · \(tabs) tab\(tabs == 1 ? "" : "s")"
            }
            results.append(AppWindowProfile(
                id: "browser-\(browserName.lowercased())-win-\(index)",
                title: display,
                profileName: profileName,
                tabCount: tabs,
                pid: pid,
                windowIndex: index,
                browserAppName: browserName,
                source: .browserScript,
                windowTitleMatch: windowName.isEmpty ? tabTitle : windowName
            ))
        }
        return results
    }

    // MARK: AX windows

    private static func axWindows(
        pid: pid_t,
        appName: String,
        browserAppName: String?,
        chromeProfiles: [String: String]
    ) -> [AppWindowProfile] {
        let appElement = AXUIElementCreateApplication(pid)
        var windowsObj: AnyObject?
        guard AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsObj) == .success,
              let windows = windowsObj as? [AXUIElement] else { return [] }

        var results: [AppWindowProfile] = []
        for (index, window) in windows.enumerated() {
            var titleObj: AnyObject?
            guard AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleObj) == .success,
                  let title = titleObj as? String else { continue }
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            let cleaned = stripAppSuffix(trimmed, appName: appName, browserAppName: browserAppName)
            let profileName = inferProfileName(
                windowTitle: trimmed,
                browserName: browserAppName ?? "",
                chromeProfiles: chromeProfiles
            )
            let display: String
            if let profileName, !profileName.isEmpty {
                display = "\(profileName) — \(truncate(cleaned, 40))"
            } else {
                display = truncate(cleaned, 52)
            }

            results.append(AppWindowProfile(
                id: "ax-\(pid)-win-\(index)-\(stableHash(trimmed))",
                title: display,
                profileName: profileName,
                tabCount: nil,
                pid: pid,
                windowIndex: index,
                browserAppName: browserAppName,
                source: .axWindow,
                windowTitleMatch: trimmed
            ))
        }
        return results
    }

    private static func closeViaAX(_ profile: AppWindowProfile) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let appElement = AXUIElementCreateApplication(profile.pid)
        var windowsObj: AnyObject?
        guard AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsObj) == .success,
              let windows = windowsObj as? [AXUIElement] else { return false }

        let target: AXUIElement?
        if let match = profile.windowTitleMatch, !match.isEmpty {
            target = windows.first { window in
                var titleObj: AnyObject?
                guard AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleObj) == .success,
                      let title = titleObj as? String else { return false }
                return title == match
            }
        } else if profile.windowIndex >= 0, profile.windowIndex < windows.count {
            target = windows[profile.windowIndex]
        } else {
            target = nil
        }
        guard let window = target else { return false }

        var buttonObj: AnyObject?
        guard AXUIElementCopyAttributeValue(window, kAXCloseButtonAttribute as CFString, &buttonObj) == .success,
              let buttonObj else { return false }
        let button = buttonObj as! AXUIElement
        return AXUIElementPerformAction(button, kAXPressAction as CFString) == .success
    }

    private static func raiseAXWindow(pid: pid_t, titleMatch: String?, index: Int) {
        let appElement = AXUIElementCreateApplication(pid)
        var windowsObj: AnyObject?
        guard AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsObj) == .success,
              let windows = windowsObj as? [AXUIElement] else { return }

        let window: AXUIElement?
        if let match = titleMatch, !match.isEmpty {
            window = windows.first { candidate in
                var titleObj: AnyObject?
                guard AXUIElementCopyAttributeValue(candidate, kAXTitleAttribute as CFString, &titleObj) == .success,
                      let title = titleObj as? String else { return false }
                return title == match
            }
        } else if index >= 0, index < windows.count {
            window = windows[index]
        } else {
            window = nil
        }
        guard let window else { return }
        AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
    }

    // MARK: Chrome profile cache

    /// Reads `profile.info_cache` from Chrome Local State (display names only — no network).
    static func chromeProfileNames() -> [String: String] {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Google/Chrome/Local State")
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let profile = json["profile"] as? [String: Any],
              let info = profile["info_cache"] as? [String: Any] else { return [:] }

        var map: [String: String] = [:]
        for (dir, value) in info {
            guard let dict = value as? [String: Any] else { continue }
            let name = (dict["name"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if let name, !name.isEmpty {
                map[dir.lowercased()] = name
                map[name.lowercased()] = name
            }
        }
        return map
    }

    private static func inferProfileName(
        windowTitle: String,
        browserName: String,
        chromeProfiles: [String: String]
    ) -> String? {
        let trimmed = windowTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Chrome / Edge / Brave often append " - Profile Name" before the app suffix.
        var working = trimmed
        for suffix in [" - \(browserName)", " — \(browserName)", " – \(browserName)"] where !browserName.isEmpty {
            if working.hasSuffix(suffix) {
                working = String(working.dropLast(suffix.count))
            }
        }

        if let dash = working.range(of: " - ", options: .backwards) {
            let candidate = String(working[dash.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            if candidate.count >= 2, candidate.count <= 32,
               !candidate.localizedCaseInsensitiveContains("http"),
               !candidate.contains(".") {
                if let mapped = chromeProfiles[candidate.lowercased()] { return mapped }
                if !chromeProfiles.isEmpty {
                    // Prefer exact known profile names when Local State is available.
                    if chromeProfiles.values.contains(where: { $0.caseInsensitiveCompare(candidate) == .orderedSame }) {
                        return candidate
                    }
                } else {
                    return candidate
                }
            }
        }

        for (_, name) in chromeProfiles {
            if trimmed.localizedCaseInsensitiveContains(name) { return name }
        }
        return nil
    }

    // MARK: Helpers

    private static func stripAppSuffix(_ title: String, appName: String, browserAppName: String?) -> String {
        var result = title
        var suffixes = [
            " - \(appName)", " — \(appName)", " – \(appName)", " | \(appName)"
        ]
        if let browserAppName {
            suffixes.append(contentsOf: [
                " - \(browserAppName)", " — \(browserAppName)", " – \(browserAppName)"
            ])
        }
        suffixes.append(contentsOf: [
            " - Google Chrome", " — Google Chrome",
            " - Brave Browser", " - Microsoft Edge",
            " - Arc", " — Arc", " - Safari", " — Safari",
            " — Cursor", " - Cursor", " — Code", " - Code",
            " — Visual Studio Code", " - Visual Studio Code"
        ])
        for suffix in suffixes {
            if result.hasSuffix(suffix) {
                result = String(result.dropLast(suffix.count))
            }
        }
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? title : result
    }

    @discardableResult
    private static func runAppleScript(_ source: String) -> Bool {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: source) else { return false }
        _ = script.executeAndReturnError(&error)
        return error == nil
    }

    private static func runAppleScriptReturning(_ source: String) -> String? {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: source) else { return nil }
        let result = script.executeAndReturnError(&error)
        guard error == nil else { return nil }
        return result.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func truncate(_ text: String, _ limit: Int) -> String {
        guard text.count > limit else { return text }
        return String(text.prefix(limit - 1)) + "…"
    }

    private static func stableHash(_ text: String) -> String {
        var hasher = Hasher()
        hasher.combine(text)
        return String(abs(hasher.finalize()), radix: 16)
    }
}
