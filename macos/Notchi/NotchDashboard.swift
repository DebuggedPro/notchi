import AppKit
import SwiftUI

// MARK: - Shared notch chrome

struct NotchAppIcon: View {
    var bundleIdentifier: String?
    var pid: Int?
    var name: String?
    var size: CGFloat = 16

    var body: some View {
        Group {
            if let image = AppIconLookup.image(bundleIdentifier: bundleIdentifier, pid: pid, name: name) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            } else {
                Image(systemName: "app.fill")
                    .font(.system(size: size * 0.72, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: size, height: size)
            }
        }
    }
}

struct NotchConnectPill: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.accentColor.opacity(0.85)))
        }
        .buttonStyle(.plain)
    }
}

struct NotchSectionLabel: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white.opacity(0.45))
            .textCase(.uppercase)
            .tracking(0.4)
    }
}

// MARK: - Today

struct NotchTodayTab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let overview = model.todayOverview
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(overview.weekdayDate.isEmpty ? TimeFormat.lockDate(Date()) : overview.weekdayDate)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(overview.workloadSummary.isEmpty ? "Connect Calendar for today's workload" : overview.workloadSummary)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                workloadBadge(overview.workload)
            }

            HStack(spacing: 6) {
                if model.settings.data.showWeather, model.weatherText != "--" {
                    metaChip(symbol: model.weatherSymbol, text: model.weatherText)
                }
                if model.settings.data.showBattery, let pct = model.batteryPercent {
                    metaChip(symbol: model.charging ? "bolt.fill" : "battery.75", text: "\(pct)%")
                }
                if model.pendingActivityCount > 0 {
                    metaChip(symbol: "bell.fill", text: "\(model.pendingActivityCount)")
                }
                Spacer()
            }

            if !overview.calendarAuthorized {
                HStack {
                    Text("Calendar stays private until you connect it.")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.6))
                    Spacer()
                    NotchConnectPill(title: "Connect Calendar") {
                        model.todayMonitor.requestCalendarAccess()
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.06)))
            } else if let next = overview.nextMeeting {
                nextMeetingCard(next)
            } else {
                Text("No more meetings today")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.vertical, 4)
            }

            if !overview.meetings.filter({ !$0.isAllDay && $0.end > Date() }).isEmpty {
                NotchSectionLabel(text: "Today's meetings")
                VStack(spacing: 4) {
                    ForEach(overview.meetings.filter { !$0.isAllDay && $0.end > Date() }.prefix(4)) { meeting in
                        meetingRow(meeting)
                    }
                }
            }

            NotchSectionLabel(text: "Important & pending")
            if !overview.remindersAuthorized {
                HStack {
                    Text("Reminders")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    NotchConnectPill(title: "Connect Reminders") {
                        model.todayMonitor.requestRemindersAccess()
                    }
                }
            } else if overview.reminders.isEmpty {
                Text("No reminders due today")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                ForEach(overview.reminders.prefix(4)) { reminder in
                    HStack(spacing: 8) {
                        Image(systemName: "checklist")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.orange)
                        Text(reminder.title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer()
                        if let due = reminder.due {
                            Text(TimeFormat.lockTime(due))
                                .font(.system(size: 10.5, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                }
            }

            let urgent = model.activityFeed.filter(\.urgent).prefix(3)
            if !urgent.isEmpty {
                ForEach(Array(urgent)) { item in
                    HStack(spacing: 8) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(tint(item.tint))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(item.detail)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.white.opacity(0.55))
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                }
            }
        }
    }

    private func nextMeetingCard(_ meeting: TodayMeeting) -> some View {
        let minutes = Int(meeting.start.timeIntervalSinceNow / 60)
        let countdown = minutes <= 0 ? "Now" : "In \(minutes)m"
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Up next · \(countdown)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Text(meeting.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(timeRange(meeting))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            if let url = meeting.joinURL {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Text("Join")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.08)))
    }

    private func meetingRow(_ meeting: TodayMeeting) -> some View {
        HStack(spacing: 8) {
            Text(TimeFormat.lockTime(meeting.start))
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
                .frame(width: 42, alignment: .leading)
            Text(meeting.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
            Spacer()
            if meeting.joinURL != nil {
                Image(systemName: "video.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.green.opacity(0.9))
            }
        }
    }

    private func workloadBadge(_ level: WorkloadLevel) -> some View {
        Text(level.title)
            .font(.system(size: 10.5, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(workloadColor(level).opacity(0.85)))
    }

    private func metaChip(symbol: String, text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol).font(.system(size: 9))
            Text(text).font(.system(size: 10.5, weight: .medium, design: .rounded))
        }
        .foregroundStyle(.white.opacity(0.8))
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Capsule().fill(.white.opacity(0.08)))
    }

    private func timeRange(_ meeting: TodayMeeting) -> String {
        "\(TimeFormat.lockTime(meeting.start)) – \(TimeFormat.lockTime(meeting.end))"
    }

    private func workloadColor(_ level: WorkloadLevel) -> Color {
        switch level {
        case .light: return .green
        case .moderate: return .orange
        case .heavy: return Color(red: 0.95, green: 0.35, blue: 0.35)
        }
    }

    private func tint(_ name: String) -> Color {
        switch name {
        case "pink": return Color(red: 0.98, green: 0.42, blue: 0.62)
        case "orange": return .orange
        case "blue": return Color(red: 0.45, green: 0.78, blue: 1.0)
        case "purple": return Color(red: 0.72, green: 0.55, blue: 1.0)
        case "green": return .green
        case "red": return Color(red: 0.95, green: 0.35, blue: 0.35)
        default: return .white.opacity(0.8)
        }
    }
}

// MARK: - Activity / CPU

struct NotchActivityTab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                NotchSectionLabel(text: "Top CPU apps")
                Spacer()
                if model.cpuSpike {
                    HStack(spacing: 4) {
                        Circle().fill(Color.orange).frame(width: 6, height: 6)
                        Text("Spike")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.orange)
                    }
                }
            }

            if model.topCPUApps.isEmpty {
                Text("Sampling CPU…")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                ForEach(model.topCPUApps.prefix(6)) { app in
                    cpuRow(app)
                }
            }

            NotchSectionLabel(text: "Live activity & pending")
            if model.activityFeed.isEmpty {
                Text("Quiet — nothing urgent right now")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                ForEach(model.activityFeed.prefix(7)) { item in
                    HStack(spacing: 8) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(item.urgent ? Color.orange : .white.opacity(0.7))
                            .frame(width: 16)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(item.detail)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.white.opacity(0.55))
                                .lineLimit(1)
                        }
                        Spacer()
                        if item.urgent {
                            Circle().fill(Color.orange).frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
    }

    private func cpuRow(_ app: TopCPUApp) -> some View {
        HStack(spacing: 8) {
            NotchAppIcon(bundleIdentifier: app.bundleIdentifier, pid: app.id, name: app.name, size: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.08))
                        Capsule()
                            .fill(app.spike ? Color.orange : Color.white.opacity(0.45))
                            .frame(width: proxy.size.width * CGFloat(min(1, app.cpuPercent / 100)))
                    }
                }
                .frame(height: 4)
            }
            VStack(alignment: .trailing, spacing: 1) {
                Text(String(format: "%.0f%%", app.cpuPercent))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(app.spike ? Color.orange : .white.opacity(0.85))
                Text(String(format: "%.0f MB", app.memoryMB))
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .frame(width: 48, alignment: .trailing)

            Button {
                AppIconLookup.activate(bundleIdentifier: app.bundleIdentifier, pid: app.id)
            } label: {
                Image(systemName: "arrow.up.forward.app")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(.white.opacity(0.1)))
            }
            .buttonStyle(.plain)
            .help("Switch to App")

            Button {
                AppIconLookup.quit(bundleIdentifier: app.bundleIdentifier, pid: app.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Quit")
        }
    }
}

// MARK: - AI

struct NotchAITab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                NotchSectionLabel(text: "AI & coding assistants")
                Spacer()
                if !model.activeAIAgents.isEmpty {
                    Text("\(model.activeAIAgents.count) live")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(red: 0.72, green: 0.55, blue: 1.0))
                }
            }

            if model.aiAgents.isEmpty {
                Text("No AI tools detected yet. Open Cursor, Claude, Codex, Grok, ChatGPT, or Ollama to see live status.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(model.aiAgents.prefix(6)) { agent in
                    agentRow(agent)
                }
            }
        }
    }

    private func agentRow(_ agent: AIAgentStatus) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                NotchAppIcon(bundleIdentifier: agent.bundleIdentifier, name: agent.name, size: 22)
                if agent.working {
                    Circle()
                        .fill(agent.state == "Thinking" ? Color.orange : Color.green)
                        .frame(width: 7, height: 7)
                        .offset(x: 2, y: -2)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(agent.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(agent.state)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(agent.working ? Color(red: 0.72, green: 0.55, blue: 1.0) : .white.opacity(0.45))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.white.opacity(0.08)))
                    Spacer()
                }
                if !agent.activity.isEmpty {
                    Text(agent.activity)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(2)
                }
                Text(agent.tokenSummary)
                    .font(.system(size: 10.5, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
                Text(String(format: "%.0f%% CPU · %.0f MB", agent.cpuPercent, agent.memoryMB))
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.4))
            }
            Button {
                AppIconLookup.activate(bundleIdentifier: agent.bundleIdentifier, pid: nil)
            } label: {
                Image(systemName: "arrow.up.forward.app")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(.white.opacity(0.1)))
            }
            .buttonStyle(.plain)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.06)))
    }
}

// MARK: - Media / Portal compact tabs

struct NotchMediaTab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if model.hasTrack {
                PlayerCard(model: model, style: .island)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "music.note")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.white.opacity(0.09)))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Nothing Playing")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(model.outputName)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                    Spacer()
                    Button { model.player.toggle() } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(.white.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.07)))
            }

            if model.showOutputPicker {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(model.outputs.prefix(4)) { device in
                        Button { model.player.selectOutput(id: device.id) } label: {
                            HStack(spacing: 6) {
                                Image(systemName: device.symbol).font(.system(size: 11))
                                Text(device.name).font(.system(size: 11.5)).lineLimit(1)
                                Spacer()
                                if device.name == model.outputName {
                                    Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                                }
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.08)))
            }

            HStack(spacing: 6) {
                Button { model.showOutputPicker.toggle() } label: {
                    Label(model.outputName, systemImage: model.outputSymbol)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
                Spacer()
                Button { model.activities.addTimer(minutes: 5) } label: {
                    Text("+5m")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct NotchPortalTab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(model.portalConnected ? Color.green : Color.white.opacity(0.35))
                    .frame(width: 8, height: 8)
                Text(model.portalConnected ? (model.portalPeerName.isEmpty ? "Connected" : model.portalPeerName) : "Not connected")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { model.settings.data.portalEnabled },
                    set: { newValue in
                        model.settings.data.portalEnabled = newValue
                        model.portal.restart()
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            }

            Text(model.portalStatus)
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.6))

            if let progress = model.portalProgress {
                ProgressView(value: progress)
                    .tint(.white)
                Text(model.portalFileName.isEmpty ? "Transferring…" : FriendlyName.format(model.portalFileName))
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.7))
            }

            HStack(spacing: 8) {
                Button { model.portal.revealFolder() } label: {
                    Label("Received", systemImage: "folder")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.white.opacity(0.1)))
                }
                .buttonStyle(.plain)

                Button { model.openSettingsInNotch(page: .portal) } label: {
                    Label("Pairing", systemImage: "qrcode")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct NotchSettingsTab: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: SettingsStore

    var body: some View {
        SettingsView(model: model, settings: settings, embedded: true)
    }
}
