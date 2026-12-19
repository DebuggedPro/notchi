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

    static func energy(_ tier: EnergyTier) -> Color {
        switch tier {
        case .low: return green
        case .moderate: return orange
        case .high: return Color(red: 0.95, green: 0.38, blue: 0.38)
        }
    }

    static func category(_ category: AppCategory) -> Color {
        switch category {
        case .aiAssistants: return purple
        case .devTools: return cyan
        case .browsers: return blue
        case .mediaComms: return pink
        case .systemOther: return Color.white.opacity(0.55)
        }
    }

    static let shareColors: [Color] = [purple, blue, cyan, orange, pink, green]
}

struct NotchEnergyPill: View {
    var tier: EnergyTier
    var label: String?

    var body: some View {
        Text(label ?? tier.title)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(NotchPalette.energy(tier))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(NotchPalette.energy(tier).opacity(0.16)))
    }
}

struct NotchOSTipFooter: View {
    var tip: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(NotchPalette.orange.opacity(0.9))
            Text(tip)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.62))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frostedGlassCard(radius: 10)
    }
}

// MARK: - Today

struct NotchTodayTab: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let overview = model.todayOverview
        let groups = model.appCategoryGroups
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                energyPulseCard
                upcomingSessionsCard(overview)
            }

            if !groups.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(groups) { group in
                            categoryChip(group)
                        }
                    }
                }
            }

            NotchOSTipFooter(tip: model.osOptimizationTip)
        }
    }

    private var energyPulseCard: some View {
        let topApp = model.topCPUApps.max(by: { $0.energyImpactScore < $1.energyImpactScore })
        let topAI = model.aiAgents.max(by: { $0.energyImpactScore < $1.energyImpactScore })
        let topName: String?
        let topMemory: Double?
        if let topApp, let topAI {
            if topApp.energyImpactScore >= topAI.energyImpactScore {
                topName = topApp.name
                topMemory = topApp.memoryMB
            } else {
                topName = topAI.name
                topMemory = topAI.memoryMB
            }
        } else if let topApp {
            topName = topApp.name
            topMemory = topApp.memoryMB
        } else if let topAI {
            topName = topAI.name
            topMemory = topAI.memoryMB
        } else {
            topName = nil
            topMemory = nil
        }
        let tier = model.systemEnergyTier
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                NotchSectionLabel(text: "Energy & OS")
                Spacer(minLength: 4)
                NotchEnergyPill(tier: tier)
            }
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 5)
                        .frame(width: 44, height: 44)
                    Circle()
                        .trim(from: 0, to: CGFloat(min(1, model.cpu / 100)))
                        .stroke(NotchPalette.energy(tier), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 44, height: 44)
                    Text(String(format: "%.0f%%", model.cpu))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("RAM \(String(format: "%.0f%%", model.memoryPressurePercent))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    if let topName, let topMemory {
                        Text("\(topName) · \(EnergyMetrics.formatMemory(topMemory))")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    } else {
                        Text("Sampling…")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frostedGlassCard(radius: 12)
    }

    private func upcomingSessionsCard(_ overview: TodayOverview) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                NotchSectionLabel(text: "Upcoming")
                Spacer(minLength: 4)
                if overview.remindersAuthorized, !overview.reminders.isEmpty {
                    Text("\(overview.reminders.count) due")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(NotchPalette.orange)
                }
            }

            if !overview.calendarAuthorized {
                Text("Calendar stays private until you connect.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(2)
                NotchConnectPill(title: "Connect Calendar") {
                    model.todayMonitor.requestCalendarAccess()
                }
            } else {
                let upcoming = overview.meetings.filter { !$0.isAllDay && $0.end > Date() }.prefix(2)
                if upcoming.isEmpty {
                    Text("No more meetings today")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    if !overview.remindersAuthorized {
                        NotchConnectPill(title: "Connect Reminders") {
                            model.todayMonitor.requestRemindersAccess()
                        }
                    }
                } else {
                    ForEach(Array(upcoming)) { meeting in
                        compactMeetingRow(meeting)
                    }
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frostedGlassCard(radius: 12)
    }

    private func compactMeetingRow(_ meeting: TodayMeeting) -> some View {
        let minutes = Int(meeting.start.timeIntervalSinceNow / 60)
        let countdown = minutes <= 0 ? "Now" : "In \(minutes)m"
        return HStack(spacing: 6) {
            Circle()
                .fill(minutes <= 15 ? NotchPalette.orange : NotchPalette.blue)
                .frame(width: 6, height: 6)
            Text("\(countdown) · \(meeting.title)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }

    private func categoryChip(_ group: AppCategoryGroup) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(NotchPalette.category(group.category))
                .frame(width: 6, height: 6)
            Text("\(group.category.shortTitle) · \(group.appCount) · \(group.memoryLabel)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.white.opacity(0.08)))
        .overlay(Capsule().strokeBorder(NotchPalette.category(group.category).opacity(0.28), lineWidth: 0.8))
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
        let groups = model.appCategoryGroups
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                NotchSectionLabel(text: "Live CPU")
                Spacer()
                Text(String(format: "%.0f%% · Mem %.0f%%", model.cpu, model.memoryPressurePercent))
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                NotchEnergyPill(tier: model.systemEnergyTier)
            }

            HStack(alignment: .center, spacing: 8) {
                cpuSparkline
                    .frame(maxWidth: .infinity)
                    .frame(height: 92)
                    .padding(8)
                    .frostedGlassCard(radius: 12)

                Chart(shareSlices) { slice in
                    SectorMark(
                        angle: .value("Share", max(slice.value, 0.05)),
                        innerRadius: .ratio(0.55),
                        angularInset: 1.5
                    )
                    .cornerRadius(3)
                    .foregroundStyle(slice.color)
                    .opacity(selectedApp == nil || selectedApp == slice.id ? 1 : 0.35)
                }
                .chartLegend(.hidden)
                .frame(width: 92, height: 92)
                .padding(8)
                .frostedGlassCard(radius: 12)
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
            }
            .frame(height: 108)

            if !groups.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(groups.prefix(5)) { group in
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(NotchPalette.category(group.category))
                                    .frame(width: 6, height: 6)
                                Text("\(group.category.shortTitle) · \(String(format: "%.0f%%", group.cpuPercent)) · \(group.memoryLabel)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.82))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                        }
                    }
                }
            }

            if model.topCPUApps.isEmpty {
                Text("Sampling CPU…")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                VStack(spacing: 3) {
                    ForEach(model.topCPUApps.prefix(6)) { app in
                        compactCPURow(app)
                    }
                }
            }

            NotchOSTipFooter(tip: model.osOptimizationTip)
        }
    }

    private var shareSlices: [ShareSlice] {
        let groups = model.appCategoryGroups
        if !groups.isEmpty {
            return groups.prefix(5).enumerated().map { index, group in
                ShareSlice(
                    id: group.category.rawValue,
                    name: group.category.shortTitle,
                    value: max(group.energyImpactScore, 0.05),
                    color: NotchPalette.shareColors[index % NotchPalette.shareColors.count]
                )
            }
        }
        return model.topCPUApps.prefix(5).enumerated().map { index, app in
            ShareSlice(
                id: "\(app.id)",
                name: app.name,
                value: max(app.energyImpactScore, 0.05),
                color: NotchPalette.shareColors[index % NotchPalette.shareColors.count]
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
                .lineStyle(StrokeStyle(lineWidth: 1.6))
            }
            if let last = history.last {
                PointMark(
                    x: .value("Time", last.date),
                    y: .value("CPU", last.cpuPercent)
                )
                .foregroundStyle(.white)
                .symbolSize(28)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 50, 100]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.white.opacity(0.08))
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text("\(Int(number))")
                            .font(.system(size: 7.5))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
            }
        }
        .chartYScale(domain: 0...100)
    }

    private func compactCPURow(_ app: TopCPUApp) -> some View {
        Button {
            AppIconLookup.activate(bundleIdentifier: app.bundleIdentifier, pid: app.id)
        } label: {
            HStack(spacing: 8) {
                NotchAppIcon(bundleIdentifier: app.bundleIdentifier, pid: app.id, name: app.name, size: 16)
                Text(app.name)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(String(format: "%.0f%%", app.cpuPercent))
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(app.spike ? NotchPalette.orange : .white.opacity(0.7))
                    .frame(width: 34, alignment: .trailing)
                Text(EnergyMetrics.formatMemory(app.memoryMB))
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(width: 52, alignment: .trailing)
                NotchEnergyPill(
                    tier: app.energyTier,
                    label: app.cpuPercent > 1 ? String(format: "%.0f%%", app.cpuPercent) : app.energyTier.title
                )
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
    }
}

// MARK: - AI

struct NotchAITab: View {
    @ObservedObject var model: AppModel
    @State private var hoveredAgentID: String?

    private struct ShareSegment: Identifiable {
        var id: String
        var name: String
        var weight: Double
        var color: Color
    }

    var body: some View {
        let agents = model.aiAgents
        let liveCount = agents.count
        let totalRAM = agents.reduce(0.0) { $0 + $1.memoryMB }
        let totalCPU = agents.reduce(0.0) { $0 + $1.cpuPercent }
        let combinedTier = EnergyTier.from(score: EnergyMetrics.impactScore(cpuPercent: totalCPU, memoryMB: totalRAM))
        let segments = shareSegments(agents)

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 8) {
                    AIOrbitalVisual(
                        active: !agents.isEmpty,
                        intensity: max(0.12, agents.map(\.cpuPercent).reduce(0, +) / 50)
                    )
                    .frame(width: 48, height: 48)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(agents.isEmpty ? "No AI Live" : "\(liveCount) AI Live")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text(agents.isEmpty ? "Waiting for assistants" : "\(EnergyMetrics.formatMemory(totalRAM)) RAM")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.55))
                        NotchEnergyPill(tier: combinedTier)
                    }
                }

                Spacer(minLength: 6)

                if !segments.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        GeometryReader { proxy in
                            let total = max(segments.map(\.weight).reduce(0, +), 0.01)
                            HStack(spacing: 2) {
                                ForEach(segments) { segment in
                                    Capsule()
                                        .fill(segment.color)
                                        .frame(width: max(4, proxy.size.width * CGFloat(segment.weight / total)))
                                }
                            }
                        }
                        .frame(height: 10)

                        HStack(spacing: 8) {
                            ForEach(segments.prefix(3)) { segment in
                                HStack(spacing: 4) {
                                    Circle().fill(segment.color).frame(width: 5, height: 5)
                                    Text(segment.name)
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.65))
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: 210)
                }
            }
            .padding(10)
            .frame(minHeight: 74)
            .frostedGlassCard(radius: 12)

            if agents.isEmpty {
                Text("No AI tools detected yet. Open Cursor, Claude, Codex, Grok, ChatGPT, or Ollama to see live energy.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)],
                    spacing: 6
                ) {
                    ForEach(agents.prefix(8)) { agent in
                        agentTile(agent)
                    }
                }
            }

            NotchOSTipFooter(tip: model.aiOptimizationTip)
        }
    }

    private func shareSegments(_ agents: [AIAgentStatus]) -> [ShareSegment] {
        agents
            .sorted { $0.energyImpactScore > $1.energyImpactScore }
            .prefix(5)
            .enumerated()
            .map { index, agent in
                ShareSegment(
                    id: agent.id,
                    name: agent.name,
                    weight: max(agent.energyImpactScore, agent.memoryMB / 250.0, 0.08),
                    color: NotchPalette.shareColors[index % NotchPalette.shareColors.count]
                )
            }
    }

    private func agentTile(_ agent: AIAgentStatus) -> some View {
        let hovering = hoveredAgentID == agent.id
        return Button {
            AppIconLookup.activate(bundleIdentifier: agent.bundleIdentifier, pid: nil)
        } label: {
            HStack(spacing: 7) {
                ZStack(alignment: .topTrailing) {
                    NotchAppIcon(bundleIdentifier: agent.bundleIdentifier, name: agent.name, size: 20)
                    if agent.working {
                        Circle()
                            .fill(agent.state == "Thinking" ? NotchPalette.orange : NotchPalette.green)
                            .frame(width: 6, height: 6)
                            .offset(x: 1, y: -1)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(agent.name)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        NotchEnergyPill(tier: agent.energyTier, label: agent.energyPillLabel)
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.forward")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white.opacity(hovering ? 0.75 : 0.28))
                    }
                    Text(agent.resourceSubtitle)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(hovering ? 0.1 : 0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.8)
        )
        .onHover { hovering in
            hoveredAgentID = hovering ? agent.id : (hoveredAgentID == agent.id ? nil : hoveredAgentID)
        }
    }
}

struct AIOrbitalVisual: View {
    var active: Bool
    var intensity: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let speed = active ? (0.55 + intensity * 1.2) : 0.16
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let scale = min(size.width, size.height) / 48
                for ring in 0..<3 {
                    let radius = (9 + CGFloat(ring) * 6) * scale
                    var path = Path()
                    path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                    context.stroke(
                        path,
                        with: .color(NotchPalette.purple.opacity(0.18 + Double(ring) * 0.08)),
                        lineWidth: 1
                    )
                    let angle = t * speed * (ring % 2 == 0 ? 1 : -1) + Double(ring)
                    let x = center.x + cos(angle) * radius
                    let y = center.y + sin(angle) * radius * 0.55
                    let glow = Path(ellipseIn: CGRect(x: x - 2.4, y: y - 2.4, width: 4.8, height: 4.8))
                    context.fill(glow, with: .color(NotchPalette.cyan.opacity(0.85)))
                }
                let coreRadius: CGFloat = 6.5 * scale
                let core = Path(ellipseIn: CGRect(x: center.x - coreRadius, y: center.y - coreRadius, width: coreRadius * 2, height: coreRadius * 2))
                context.fill(core, with: .color(NotchPalette.purple.opacity(active ? 0.55 : 0.25)))
            }
            .rotation3DEffect(.degrees(sin(t * speed) * 10), axis: (x: 1, y: 0.2, z: 0), perspective: 0.45)
            .rotation3DEffect(.degrees(t * speed * 7), axis: (x: 0.1, y: 1, z: 0), perspective: 0.45)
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
