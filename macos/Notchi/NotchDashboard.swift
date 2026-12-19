import AppKit
import Charts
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

private enum NotchPalette {
    static let blue = Color(red: 0.35, green: 0.72, blue: 1.0)
    static let green = Color(red: 0.32, green: 0.88, blue: 0.55)
    static let orange = Color(red: 1.0, green: 0.62, blue: 0.28)
    static let purple = Color(red: 0.72, green: 0.55, blue: 1.0)
    static let pink = Color(red: 0.98, green: 0.42, blue: 0.62)
    static let cyan = Color(red: 0.35, green: 0.92, blue: 0.95)
}

// MARK: - Today

struct NotchTodayTab: View {
    @ObservedObject var model: AppModel
    @State private var selectedSlice: String?

    private struct DaySlice: Identifiable {
        var id: String
        var label: String
        var hours: Double
        var color: Color
    }

    var body: some View {
        let overview = model.todayOverview
        let slices = daySlices(overview)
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

            // Interactive day-breakdown donut + 24h timeline (replaces duplicate weather/battery pills).
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Chart(slices) { slice in
                        SectorMark(
                            angle: .value("Hours", max(slice.hours, 0.05)),
                            innerRadius: .ratio(0.58),
                            angularInset: 2
                        )
                        .cornerRadius(5)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [slice.color, slice.color.opacity(0.55)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .opacity(selectedSlice == nil || selectedSlice == slice.id ? 1 : 0.35)
                    }
                    .chartLegend(.hidden)
                    .frame(width: 108, height: 108)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if let current = selectedSlice,
                               let index = slices.firstIndex(where: { $0.id == current }) {
                                selectedSlice = slices[(index + 1) % slices.count].id
                            } else {
                                selectedSlice = slices.first?.id
                            }
                        }
                    }

                    VStack(spacing: 1) {
                        Text(selectedSlice.flatMap { id in slices.first(where: { $0.id == id })?.label } ?? overview.workload.title)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                        Text("\(overview.meetingCount) mtg")
                            .font(.system(size: 9.5, design: .rounded))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(slices) { slice in
                        HStack(spacing: 6) {
                            Circle().fill(slice.color).frame(width: 7, height: 7)
                            Text(slice.label)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            Text(formatHours(slice.hours))
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                    dayProgressTimeline(overview)
                }
            }
            .padding(10)
            .frostedGlassCard(radius: 14)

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
                .frostedGlassCard(radius: 12)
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

    private func daySlices(_ overview: TodayOverview) -> [DaySlice] {
        let booked = max(0.05, overview.bookedHours)
        let focus = max(0.05, overview.focusHoursLeft)
        let elapsed = max(0.05, Self.elapsedDayHours())
        return [
            DaySlice(id: "booked", label: "Booked", hours: booked, color: NotchPalette.blue),
            DaySlice(id: "focus", label: "Focus left", hours: focus, color: NotchPalette.green),
            DaySlice(id: "elapsed", label: "Elapsed", hours: elapsed, color: NotchPalette.purple.opacity(0.85))
        ]
    }

    private func dayProgressTimeline(_ overview: TodayOverview) -> some View {
        let hour = Calendar.current.component(.hour, from: Date())
        return VStack(alignment: .leading, spacing: 4) {
            Text("24-hour progress")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.4))
            Chart {
                ForEach(0..<24, id: \.self) { h in
                    let meetingHere = overview.meetings.contains {
                        !$0.isAllDay && Calendar.current.component(.hour, from: $0.start) == h
                    }
                    BarMark(
                        x: .value("Hour", h),
                        y: .value("Block", meetingHere ? 1.0 : 0.22)
                    )
                    .foregroundStyle(meetingHere ? NotchPalette.blue : Color.white.opacity(0.12))
                    .cornerRadius(2)
                }
                RuleMark(x: .value("Now", hour))
                    .foregroundStyle(NotchPalette.orange)
                    .lineStyle(StrokeStyle(lineWidth: 1.5))
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 28)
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
        .frostedGlassCard(radius: 12)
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

    private func formatHours(_ hours: Double) -> String {
        let totalMinutes = Int((hours * 60).rounded())
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        if h == 0 { return "\(m)m" }
        if m == 0 { return "\(h)h" }
        return "\(h)h \(m)m"
    }

    private static func elapsedDayHours(now: Date = Date()) -> Double {
        let start = Calendar.current.startOfDay(for: now)
        return max(0, now.timeIntervalSince(start) / 3600)
    }

    private func tint(_ name: String) -> Color {
        switch name {
        case "pink": return NotchPalette.pink
        case "orange": return .orange
        case "blue": return NotchPalette.blue
        case "purple": return NotchPalette.purple
        case "green": return .green
        case "red": return Color(red: 0.95, green: 0.35, blue: 0.35)
        default: return .white.opacity(0.8)
        }
    }
}

// MARK: - Activity / CPU

struct NotchActivityTab: View {
    @ObservedObject var model: AppModel
    @State private var selectedApp: String?

    private struct ShareSlice: Identifiable {
        var id: String
        var name: String
        var value: Double
        var color: Color
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                NotchSectionLabel(text: "Live CPU")
                Spacer()
                Text(String(format: "%.0f%% · Mem %.0f%%", model.cpu, model.memoryPressurePercent))
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                if model.cpuSpike {
                    HStack(spacing: 4) {
                        Circle().fill(Color.orange).frame(width: 6, height: 6)
                        Text("Spike")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.orange)
                    }
                }
            }

            cpuSparkline
                .frame(height: 72)
                .padding(8)
                .frostedGlassCard(radius: 12)

            if !model.topCPUApps.isEmpty {
                HStack(alignment: .center, spacing: 10) {
                    Chart(shareSlices) { slice in
                        SectorMark(
                            angle: .value("Share", max(slice.value, 0.1)),
                            innerRadius: .ratio(0.55),
                            angularInset: 2
                        )
                        .cornerRadius(4)
                        .foregroundStyle(slice.color)
                        .opacity(selectedApp == nil || selectedApp == slice.id ? 1 : 0.35)
                    }
                    .chartLegend(.hidden)
                    .frame(width: 88, height: 88)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            let slices = shareSlices
                            if let current = selectedApp,
                               let index = slices.firstIndex(where: { $0.id == current }) {
                                selectedApp = slices[(index + 1) % slices.count].id
                            } else {
                                selectedApp = slices.first?.id
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        NotchSectionLabel(text: "Top apps")
                        ForEach(model.topCPUApps.prefix(4)) { app in
                            HStack(spacing: 6) {
                                NotchAppIcon(bundleIdentifier: app.bundleIdentifier, pid: app.id, name: app.name, size: 14)
                                Text(app.name)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(1)
                                Spacer()
                                Text(String(format: "%.0f%%", app.cpuPercent))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                        }
                    }
                }
                .padding(8)
                .frostedGlassCard(radius: 12)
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
                ForEach(model.activityFeed.prefix(5)) { item in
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

    private var shareSlices: [ShareSlice] {
        let colors: [Color] = [NotchPalette.blue, NotchPalette.green, NotchPalette.orange, NotchPalette.purple, NotchPalette.pink, NotchPalette.cyan]
        return model.topCPUApps.prefix(5).enumerated().map { index, app in
            ShareSlice(
                id: "\(app.id)",
                name: app.name,
                value: max(app.cpuPercent, app.memoryMB / 50),
                color: colors[index % colors.count]
            )
        }
    }

    private var cpuSparkline: some View {
        let history = model.cpuHistory
        return Chart {
            ForEach(history) { sample in
                AreaMark(
                    x: .value("Time", sample.date),
                    y: .value("CPU", sample.cpuPercent)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [NotchPalette.blue.opacity(0.45), NotchPalette.blue.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                LineMark(
                    x: .value("Time", sample.date),
                    y: .value("CPU", sample.cpuPercent)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(NotchPalette.blue)
                .lineStyle(StrokeStyle(lineWidth: 1.8))
            }
            if let last = history.last {
                PointMark(
                    x: .value("Time", last.date),
                    y: .value("CPU", last.cpuPercent)
                )
                .foregroundStyle(.white)
                .symbolSize(36)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 50, 100]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.white.opacity(0.08))
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text("\(Int(number))")
                            .font(.system(size: 8))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
            }
        }
        .chartYScale(domain: 0...100)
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
                Text("Switch")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.white.opacity(0.12)))
            }
            .buttonStyle(.plain)
            .help("Switch to App")

            Button {
                AppIconLookup.quit(bundleIdentifier: app.bundleIdentifier, pid: app.id)
            } label: {
                Text("Quit")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.white.opacity(0.08)))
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
                        .foregroundStyle(NotchPalette.purple)
                }
            }

            AIOrbitalVisual(
                active: !model.activeAIAgents.isEmpty,
                intensity: max(0.15, model.activeAIAgents.map(\.cpuPercent).reduce(0, +) / 40)
            )
            .frame(height: 96)
            .frostedGlassCard(radius: 14)

            if !model.aiAgents.isEmpty {
                Chart(model.aiAgents.prefix(6)) { agent in
                    BarMark(
                        x: .value("CPU", max(agent.cpuPercent, 0.5)),
                        y: .value("Agent", agent.name)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [NotchPalette.purple, NotchPalette.blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(4)
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine().foregroundStyle(Color.white.opacity(0.08))
                        AxisValueLabel().foregroundStyle(Color.white.opacity(0.4))
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel().foregroundStyle(Color.white.opacity(0.7))
                    }
                }
                .frame(height: CGFloat(min(6, max(1, model.aiAgents.count)) * 26 + 8))
                .padding(8)
                .frostedGlassCard(radius: 12)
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
                        .foregroundStyle(agent.working ? NotchPalette.purple : .white.opacity(0.45))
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
                if !agent.ollamaModels.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(agent.ollamaModels) { modelInfo in
                                Text("\(modelInfo.name) · \(modelInfo.sizeLabel)")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(NotchPalette.cyan.opacity(0.22)))
                            }
                        }
                    }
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
        .frostedGlassCard(radius: 12)
    }
}

struct AIOrbitalVisual: View {
    var active: Bool
    var intensity: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let speed = active ? (0.6 + intensity * 1.4) : 0.18
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for ring in 0..<3 {
                    let radius = 18 + CGFloat(ring) * 14
                    var path = Path()
                    path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                    context.stroke(
                        path,
                        with: .color(NotchPalette.purple.opacity(0.18 + Double(ring) * 0.08)),
                        lineWidth: 1.2
                    )
                    let angle = t * speed * (ring % 2 == 0 ? 1 : -1) + Double(ring)
                    let x = center.x + cos(angle) * radius
                    let y = center.y + sin(angle) * radius * 0.55
                    let glow = Path(ellipseIn: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7))
                    context.fill(glow, with: .color(NotchPalette.cyan.opacity(0.85)))
                }
                let core = Path(ellipseIn: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
                context.fill(core, with: .color(NotchPalette.purple.opacity(active ? 0.55 : 0.25)))
            }
            .rotation3DEffect(.degrees(sin(t * speed) * 12), axis: (x: 1, y: 0.2, z: 0), perspective: 0.45)
            .rotation3DEffect(.degrees(t * speed * 8), axis: (x: 0.1, y: 1, z: 0), perspective: 0.45)
        }
    }
}

// MARK: - Media / Portal compact tabs

struct NotchMediaTab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if model.hasTrack {
                PlayerCard(model: model, style: .island)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                .frostedGlassCard(radius: 14)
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
                .frostedGlassCard(radius: 12)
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
        .frame(maxWidth: .infinity, alignment: .leading)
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
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
    }
}
