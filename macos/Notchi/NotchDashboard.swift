import AppKit
import Charts
import SwiftUI

// MARK: - Shared notch chrome

struct NotchAppIcon: View {
    var bundleIdentifier: String?
    var pid: Int?
    var name: String?
    var iconPath: String? = nil
    var size: CGFloat = 16

    var body: some View {
        Group {
            if let image = AppIconLookup.image(iconPath: iconPath, bundleIdentifier: bundleIdentifier, pid: pid, name: name) {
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

struct NotchScopePill: View {
    var scopes: [AppUsageScope]
    @Binding var selection: AppUsageScope

    var body: some View {
        HStack(spacing: 2) {
            ForEach(scopes) { scope in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { selection = scope }
                } label: {
                    Text(scope.title)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(selection == scope ? Color.white : Color.white.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(selection == scope ? Color.white.opacity(0.20) : Color.white.opacity(0.08))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            selection == scope ? Color.white.opacity(0.42) : Color.clear,
                                            lineWidth: 0.9
                                        )
                                )
                                .shadow(
                                    color: selection == scope ? Color.black.opacity(0.28) : .clear,
                                    radius: 3,
                                    y: 1
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Capsule().fill(Color.white.opacity(0.08)))
    }
}

/// Compact icon halo dock — real macOS app icons with time / RAM badges.
struct NotchIconHaloDock: View {
    var rows: [AppUsageSummaryRow]
    var badgeMode: BadgeMode = .duration
    @Binding var selectedID: String?

    enum BadgeMode {
        case duration
        case memory
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(rows.prefix(8)) { row in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            if selectedID == row.id {
                                AppIconLookup.activate(bundleIdentifier: row.bundleIdentifier, pid: row.primaryPID)
                                selectedID = nil
                            } else {
                                selectedID = row.id
                            }
                        }
                    } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                Circle()
                                    .stroke(
                                        AngularGradient(
                                            colors: [
                                                NotchPalette.category(row.category),
                                                NotchPalette.category(row.category).opacity(0.25),
                                                NotchPalette.category(row.category)
                                            ],
                                            center: .center
                                        ),
                                        lineWidth: 2
                                    )
                                    .frame(width: 40, height: 40)
                                    .opacity(selectedID == row.id || row.isLive ? 1 : 0.55)
                                NotchAppIcon(
                                    bundleIdentifier: row.bundleIdentifier,
                                    pid: row.primaryPID,
                                    name: row.name,
                                    iconPath: row.iconPath,
                                    size: 32
                                )
                            }
                            Text(badge(for: row))
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                        }
                        .frame(width: 52)
                    }
                    .buttonStyle(.plain)
                    .help(detailHelp(row))
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: 56)
    }

    private func badge(for row: AppUsageSummaryRow) -> String {
        switch badgeMode {
        case .duration:
            return AppUsageFormat.duration(row.displaySeconds)
        case .memory:
            return EnergyMetrics.formatMemory(row.memoryMB > 0 ? row.memoryMB : row.peakMemoryMB)
        }
    }

    private func detailHelp(_ row: AppUsageSummaryRow) -> String {
        let active = AppUsageFormat.duration(row.activeSeconds)
        let running = AppUsageFormat.duration(row.runningSeconds)
        return "\(row.name) · active \(active) · running \(running) · \(EnergyMetrics.formatMemory(max(row.memoryMB, row.peakMemoryMB))) · \(row.energyTier.title)"
    }
}

struct NotchUsageDetailPill: View {
    var row: AppUsageSummaryRow

    var body: some View {
        HStack(spacing: 8) {
            NotchAppIcon(
                bundleIdentifier: row.bundleIdentifier,
                pid: row.primaryPID,
                name: row.name,
                iconPath: row.iconPath,
                size: 18
            )
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("24h \(AppUsageFormat.duration(row.runningSeconds)) · active \(AppUsageFormat.duration(row.activeSeconds)) · \(EnergyMetrics.formatMemory(max(row.memoryMB, row.peakMemoryMB)))")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            NotchEnergyPill(tier: row.energyTier)
            InteractiveActionPill(title: "Switch", tone: .focus) {
                AppIconLookup.activate(bundleIdentifier: row.bundleIdentifier, pid: row.primaryPID)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frostedGlassCard(radius: 10)
    }
}

struct NotchConnectPill: View {
    var title: String
    var action: () -> Void

    var body: some View {
        InteractiveActionPill(title: title, tone: .accent, compact: false, action: action)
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
        case .devTools: return green // emerald for Dev
        case .browsers: return cyan
        case .mediaComms: return pink
        case .systemOther: return Color(red: 0.78, green: 0.72, blue: 0.55) // soft amber/silver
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

/// Compact glass row for a live conversation / window / tab with one-click Open.
struct ActiveConversationRow: View {
    @ObservedObject var model: AppModel
    var conversation: ActiveConversation
    var compact: Bool

    @State private var hovering = false

    var body: some View {
        let actionState = model.appActionState(for: conversation.id)
        let rowLocked = actionState?.locksRow == true
        HStack(spacing: 8) {
            NotchAppIcon(
                bundleIdentifier: conversation.bundleIdentifier,
                pid: conversation.pid.map { Int($0) },
                name: conversation.appName,
                size: compact ? 18 : 22
            )
            VStack(alignment: .leading, spacing: 1) {
                Text(conversation.title)
                    .font(.system(size: compact ? 11 : 11.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(conversation.summary)
                    .font(.system(size: compact ? 9 : 9.5))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            conversationAction(state: actionState)
        }
        .padding(.horizontal, compact ? 8 : 9)
        .padding(.vertical, compact ? 6 : 7)
        .frame(minHeight: compact ? 36 : 44, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(hovering || rowLocked ? 0.1 : 0.06))
        )
        .luminousHoverChrome(
            tone: .focus,
            hovering: hovering && !rowLocked,
            enabled: !rowLocked,
            cornerRadius: 10,
            shape: .rounded
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(hovering ? 0 : 0.08), lineWidth: 0.8)
        )
        .opacity(rowLocked ? 0.92 : 1)
        .onHover { inside in
            hovering = inside && !rowLocked
        }
        .notchPointingHand(enabled: !rowLocked)
        .animation(.easeOut(duration: 0.16), value: actionState)
    }

    @ViewBuilder
    private func conversationAction(state: AppRowActionState?) -> some View {
        switch state {
        case .switching:
            AppRowProgressPill(label: "Opening…", progress: nil, tone: .focus)
        case .closing(_, let stepLabel):
            AppRowProgressPill(label: stepLabel, progress: nil, tone: .danger)
        case .closed:
            AppRowProgressPill(label: "Opened ✓", progress: 1, tone: .success)
        case .needsAttention(let message):
            Text(message)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.orange.opacity(0.9))
                .lineLimit(1)
        case .none:
            InteractiveActionPill(title: "Open ↗", tone: .focus) {
                model.openConversation(conversation)
            }
        }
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
    @State private var pulseScope: AppUsageScope = .day24h
    @State private var selectedHaloID: String?

    var body: some View {
        let overview = model.todayOverview
        let groups = model.appCategoryGroups
        let needsConnect = !overview.calendarAuthorized || !overview.remindersAuthorized
        let haloRows = pulseScope == .week7d ? model.appUsage7d.rows : model.appUsage24h.rows
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                energyPulseCard
                upcomingSessionsCard(overview)
            }

            if !haloRows.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        NotchSectionLabel(text: "App runtime")
                        Spacer(minLength: 4)
                        NotchScopePill(scopes: [.day24h, .week7d], selection: $pulseScope)
                    }
                    NotchIconHaloDock(rows: haloRows, selectedID: $selectedHaloID)
                    if let selected = haloRows.first(where: { $0.id == selectedHaloID }) {
                        NotchUsageDetailPill(row: enrichedDetail(selected))
                    }
                }
                .padding(8)
                .frostedGlassCard(radius: 12)
            }

            if needsConnect {
                connectStrip(overview)
            }

            if !model.activeConversations.isEmpty {
                happeningNowStrip
            }

            if !groups.isEmpty {
                groupedShareBar(groups: groups)
            }

            NotchOSTipFooter(tip: model.osOptimizationTip)
        }
    }

    private var happeningNowStrip: some View {
        let top = Array(model.activeConversations.prefix(2))
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                NotchSectionLabel(text: "Happening Now")
                Spacer(minLength: 4)
                Text("\(model.activeConversations.count)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
            }
            ForEach(top) { conversation in
                ActiveConversationRow(model: model, conversation: conversation, compact: true)
            }
        }
        .padding(8)
        .frostedGlassCard(radius: 12)
    }

    private func enrichedDetail(_ row: AppUsageSummaryRow) -> AppUsageSummaryRow {
        var next = row
        if pulseScope == .week7d {
            // Show 7d totals with 24h active as comparison when available.
            if let day = model.appUsage24h.rows.first(where: { $0.id == row.id }) {
                next.activeSeconds = day.activeSeconds
            }
        }
        return next
    }

    private var energyPulseCard: some View {
        let topApp = model.topCPUApps.max(by: { $0.smoothedEnergyImpact < $1.smoothedEnergyImpact })
        let topAI = model.aiAgents.max(by: { $0.energyImpactScore < $1.energyImpactScore })
        let topName: String?
        let topMemory: Double?
        if let topApp, let topAI {
            if topApp.smoothedEnergyImpact >= topAI.energyImpactScore {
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
        let runtimeTotal = pulseScope == .week7d
            ? model.appUsage7d.totalRunningSeconds
            : model.appUsage24h.totalRunningSeconds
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
                    Circle()
                        .trim(from: 0, to: CGFloat(min(1, model.cpu / 100)))
                        .stroke(NotchPalette.energy(tier), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(String(format: "%.0f%%", model.cpu))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(width: 44, height: 44)
                .padding(4)
                VStack(alignment: .leading, spacing: 2) {
                    Text("RAM \(String(format: "%.0f%%", model.memoryPressurePercent))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    if runtimeTotal > 30 {
                        Text("\(pulseScope.title) · \(AppUsageFormat.duration(runtimeTotal))")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    } else if let topName, let topMemory {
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
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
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

            if overview.calendarAuthorized {
                let upcoming = overview.meetings.filter { !$0.isAllDay && $0.end > Date() }.prefix(2)
                if upcoming.isEmpty {
                    Text("No meetings booked")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                } else {
                    ForEach(Array(upcoming)) { meeting in
                        compactMeetingRow(meeting)
                    }
                }
            } else {
                Text("Connect Calendar for sessions")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
        .frostedGlassCard(radius: 12)
    }

    private func connectStrip(_ overview: TodayOverview) -> some View {
        HStack(spacing: 8) {
            Text("Calendar & Reminders")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
            Spacer(minLength: 4)
            if !overview.calendarAuthorized {
                NotchConnectPill(title: "Calendar") {
                    model.todayMonitor.requestCalendarAccess()
                }
            }
            if !overview.remindersAuthorized {
                NotchConnectPill(title: "Reminders") {
                    model.todayMonitor.requestRemindersAccess()
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frostedGlassCard(radius: 10)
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

    private func groupedShareBar(groups: [AppCategoryGroup]) -> some View {
        let total = max(groups.map(\.memoryMB).reduce(0, +), 1)
        return VStack(alignment: .leading, spacing: 6) {
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(groups) { group in
                        Capsule()
                            .fill(NotchPalette.category(group.category))
                            .frame(width: max(6, proxy.size.width * CGFloat(group.memoryMB / total)))
                    }
                }
            }
            .frame(height: 10)
            .padding(.vertical, 2)

            GroupedConsumptionLegend(groups: groups, compact: true)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frostedGlassCard(radius: 10)
    }
}

/// Non-truncating category memory chips for the grouped consumption bar.
struct GroupedConsumptionLegend: View {
    var groups: [AppCategoryGroup]
    var compact: Bool = false

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: compact ? 68 : 76), spacing: 6, alignment: .leading)],
            alignment: .leading,
            spacing: 4
        ) {
            ForEach(groups) { group in
                HStack(spacing: 4) {
                    Circle()
                        .fill(NotchPalette.category(group.category))
                        .frame(width: compact ? 5 : 6, height: compact ? 5 : 6)
                    Text("\(group.category.legendTitle) \(EnergyMetrics.formatMemoryCompact(group.memoryMB))")
                        .font(.system(size: compact ? 9.5 : 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: true, vertical: false)
                    if group.energyTier != .low {
                        Circle()
                            .fill(NotchPalette.energy(group.energyTier))
                            .frame(width: 4, height: 4)
                            .help(group.energyTier.fullTitle)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }
}

// MARK: - Activity / CPU

struct NotchActivityTab: View {
    @ObservedObject var model: AppModel
    @State private var selectedHaloID: String?
    @State private var expandedRowID: String?
    @State private var hoveredCPUAppKey: String?

    private var scope: Binding<AppUsageScope> {
        Binding(
            get: { model.activityScope },
            set: { model.activityScope = $0 }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                NotchSectionLabel(text: "Apps & Energy")
                Spacer(minLength: 6)
                Text(String(format: "%.0f%% · Mem %.0f%%", model.cpu, model.memoryPressurePercent))
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                NotchScopePill(scopes: [.live, .day24h, .week7d], selection: scope)
            }

            // Live uses the dense icon-ring grid instead of the halo dock.
            if model.activityScope != .live {
                let haloRows = haloRowsForScope
                if !haloRows.isEmpty {
                    NotchIconHaloDock(
                        rows: haloRows,
                        badgeMode: .duration,
                        selectedID: $selectedHaloID
                    )
                    if let selected = haloRows.first(where: { $0.id == selectedHaloID }) {
                        NotchUsageDetailPill(row: selected)
                    }
                }
            }

            switch model.activityScope {
            case .live:
                liveBody
            case .day24h:
                dayBody
            case .week7d:
                weekBody
            }

            NotchOSTipFooter(tip: model.osOptimizationTip)
        }
        .onChange(of: model.activityScope) { _, newScope in
            if newScope != .live {
                model.selectCPUApp(nil)
            }
        }
    }

    private var haloRowsForScope: [AppUsageSummaryRow] {
        switch model.activityScope {
        case .live: return model.appUsageLive.rows
        case .day24h: return model.appUsage24h.rows
        case .week7d: return model.appUsage7d.rows
        }
    }

    // MARK: Live

    private var liveBody: some View {
        let groups = model.appCategoryGroups
        let apps = model.displayedTopCPUApps(limit: 20)
        let totalWeight = max(
            max(apps.map(\.consumptionShareWeight).reduce(0, +), 0.01),
            max(model.topCPUApps.map(\.consumptionShareWeight).reduce(0, +), 0.01)
        )
        return VStack(alignment: .leading, spacing: 8) {
            if !groups.isEmpty {
                groupedConsumptionGraph(groups)
            }
            if apps.isEmpty {
                Text("Sampling CPU…")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(minimum: 64, maximum: 88), spacing: 4), count: 5),
                    spacing: 6
                ) {
                    ForEach(apps) { app in
                        cpuIconRingCell(app, totalWeight: totalWeight)
                    }
                }

                if let selected = model.selectedCPUApp() {
                    CPUAppInspectorDrawer(model: model, app: selected)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity
                        ))
                }
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.84), value: model.selectedCPUAppKey)
    }

    private func cpuIconRingCell(_ app: TopCPUApp, totalWeight: Double) -> some View {
        let share = min(1, app.consumptionShareWeight / max(totalWeight, 0.01))
        let clampedShare = max(0.08, share)
        let uptime = model.appUsageLive.rows.first(where: {
            $0.bundleIdentifier == app.bundleIdentifier || $0.name == app.name
        })?.sessionUptimeSeconds ?? 0
        let key = app.actionKey
        let actionState = model.appActionState(for: key)
        let selected = model.selectedCPUAppKey == key
        let hovering = hoveredCPUAppKey == key
        let metricLine: String = {
            let mem = EnergyMetrics.formatMemoryCompact(app.memoryMB)
            if uptime > 30 {
                return "\(mem) · \(AppUsageFormat.duration(uptime))"
            }
            return mem
        }()

        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                model.selectCPUApp(app)
            }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 3.5)
                        .frame(width: 44, height: 44)
                    Circle()
                        .trim(from: 0, to: clampedShare)
                        .stroke(
                            NotchPalette.category(app.category),
                            style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 44, height: 44)
                    NotchAppIcon(
                        bundleIdentifier: app.bundleIdentifier,
                        pid: app.primaryPID,
                        name: app.name,
                        size: 30
                    )
                    if let actionState {
                        cpuRingActionOverlay(actionState)
                    }
                }
                .frame(width: 48, height: 48)
                .overlay {
                    if selected {
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.85),
                                        Color.white.opacity(0.25),
                                        Color.white.opacity(0.7)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.6
                            )
                            .frame(width: 50, height: 50)
                            .shadow(color: Color.white.opacity(0.35), radius: 6, y: 0)
                    } else if hovering {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.45), lineWidth: 1.2)
                            .frame(width: 50, height: 50)
                            .shadow(color: NotchPalette.category(app.category).opacity(0.45), radius: 7, y: 0)
                    }
                }

                Text(app.shortDisplayName)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(metricLine)
                    .font(.system(size: 8.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(minWidth: 68, maxWidth: 76, minHeight: 68)
            .contentShape(Rectangle())
        }
        .buttonStyle(NotchPressButtonStyle())
        .onHover { inside in
            hoveredCPUAppKey = inside ? key : (hoveredCPUAppKey == key ? nil : hoveredCPUAppKey)
        }
        .notchPointingHand()
        .help("\(app.name) · \(EnergyMetrics.formatMemory(app.memoryMB)) · \(app.energyTier.fullTitle)")
        .animation(.easeOut(duration: 0.16), value: actionState)
        .animation(.easeOut(duration: 0.14), value: hovering)
    }

    @ViewBuilder
    private func cpuRingActionOverlay(_ state: AppRowActionState) -> some View {
        switch state {
        case .closing:
            spinningRing(color: Color(red: 0.95, green: 0.38, blue: 0.42))
        case .switching:
            spinningRing(color: NotchPalette.cyan)
        case .closed:
            Circle()
                .strokeBorder(NotchPalette.green.opacity(0.85), lineWidth: 2.2)
                .frame(width: 44, height: 44)
                .allowsHitTesting(false)
        case .needsAttention, .none:
            EmptyView()
        }
    }

    private func spinningRing(color: Color) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                .rotationEffect(.degrees((t.truncatingRemainder(dividingBy: 1.0) / 1.0) * 360))
                .frame(width: 44, height: 44)
        }
        .allowsHitTesting(false)
    }

    // MARK: 24h

    private var dayBody: some View {
        let snap = model.appUsage24h
        let maxHour = max(snap.hourly.map(\.activeSeconds).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("24h Total")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                        Text(AppUsageFormat.duration(snap.totalRunningSeconds))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Active")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                        Text(AppUsageFormat.duration(snap.totalActiveSeconds))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(NotchPalette.green)
                    }
                }

                Chart {
                    ForEach(snap.hourly) { point in
                        BarMark(
                            x: .value("Hour", point.hour),
                            y: .value("Time", max(point.activeSeconds, point.activeSeconds > 0 ? point.activeSeconds : 0))
                        )
                        .foregroundStyle(NotchPalette.category(point.category).opacity(point.activeSeconds > 0 ? 0.9 : 0.12))
                        .cornerRadius(2)
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .chartYScale(domain: 0...(maxHour * 1.08))
                .frame(height: 42)
                .clipped()

                if !snap.rows.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(snap.rows.prefix(5)) { row in
                            HStack(spacing: 4) {
                                NotchAppIcon(
                                    bundleIdentifier: row.bundleIdentifier,
                                    pid: row.primaryPID,
                                    name: row.name,
                                    iconPath: row.iconPath,
                                    size: 14
                                )
                                Text(AppUsageFormat.duration(row.runningSeconds))
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.white.opacity(0.07)))
                        }
                    }
                }
            }
            .padding(10)
            .frostedGlassCard(radius: 12)

            VStack(spacing: 3) {
                ForEach(snap.rows.prefix(5)) { row in
                    usageRow(row, maxSeconds: max(snap.rows.first?.runningSeconds ?? 1, 1), showDailyAvg: false)
                }
            }
        }
    }

    // MARK: 7d

    private var weekBody: some View {
        let snap = model.appUsage7d
        let stackCategories: [AppCategory] = [.aiAssistants, .devTools, .browsers, .mediaComms]
        let marks: [(id: String, day: String, category: AppCategory, hours: Double)] = snap.daily.flatMap { day in
            stackCategories.compactMap { category in
                let value = day.secondsByCategory[category] ?? 0
                guard value > 0 else { return nil }
                return ("\(day.dayKey)-\(category.rawValue)", day.weekdayLabel, category, value / 3600)
            }
        }
        return VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("7-Day Total")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                        Text(AppUsageFormat.duration(snap.totalRunningSeconds))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    if let top = snap.topCategoryShare.first {
                        Text("\(top.category.shortTitle) \(Int(top.percent))%")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(NotchPalette.category(top.category))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(NotchPalette.category(top.category).opacity(0.16)))
                    }
                }

                Chart {
                    ForEach(marks, id: \.id) { mark in
                        BarMark(
                            x: .value("Day", mark.day),
                            y: .value("Time", mark.hours)
                        )
                        .foregroundStyle(NotchPalette.category(mark.category))
                        .cornerRadius(2)
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(Color.white.opacity(0.45))
                            .font(.system(size: 8, weight: .semibold))
                    }
                }
                .chartYAxis(.hidden)
                .frame(height: 52)
                .clipped()
            }
            .padding(10)
            .frostedGlassCard(radius: 12)

            VStack(spacing: 3) {
                ForEach(snap.rows.prefix(5)) { row in
                    usageRow(row, maxSeconds: max(snap.rows.first?.runningSeconds ?? 1, 1), showDailyAvg: true)
                }
            }
        }
    }

    private func groupedConsumptionGraph(_ groups: [AppCategoryGroup]) -> some View {
        let totalMemory = max(groups.map(\.memoryMB).reduce(0, +), 1)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                NotchSectionLabel(text: "Grouped consumption")
                Spacer()
            }
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(groups) { group in
                        Capsule()
                            .fill(NotchPalette.category(group.category))
                            .frame(width: max(8, proxy.size.width * CGFloat(group.memoryMB / totalMemory)))
                            .help("\(group.category.title): \(group.memoryLabel) · \(group.energyTier.title)")
                    }
                }
            }
            .frame(height: 12)
            .padding(.vertical, 1)

            GroupedConsumptionLegend(groups: groups)
        }
        .padding(10)
        .frostedGlassCard(radius: 12)
    }

    private func usageRow(_ row: AppUsageSummaryRow, maxSeconds: Double, showDailyAvg: Bool) -> some View {
        let share = CGFloat(min(1, row.runningSeconds / max(maxSeconds, 1)))
        let expanded = expandedRowID == row.id
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                expandedRowID = expanded ? nil : row.id
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    NotchAppIcon(
                        bundleIdentifier: row.bundleIdentifier,
                        pid: row.primaryPID,
                        name: row.name,
                        iconPath: row.iconPath,
                        size: 28
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(row.name)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(row.category.shortTitle)
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(NotchPalette.category(row.category))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(NotchPalette.category(row.category).opacity(0.16)))
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.08))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                NotchPalette.category(row.category),
                                                NotchPalette.category(row.category).opacity(0.55)
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(4, proxy.size.width * share))
                            }
                        }
                        .frame(height: 5)
                    }
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(AppUsageFormat.duration(row.runningSeconds))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                        if showDailyAvg {
                            Text(AppUsageFormat.dailyAverage(totalSeconds: row.runningSeconds))
                                .font(.system(size: 9))
                                .foregroundStyle(.white.opacity(0.45))
                        } else {
                            Text("\(Int(row.sharePercent))%")
                                .font(.system(size: 9))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                    }
                    .frame(width: 58, alignment: .trailing)
                }
                if expanded {
                    HStack(spacing: 8) {
                        Text("Active \(AppUsageFormat.duration(row.activeSeconds))")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(NotchPalette.green)
                        Text("Bg \(AppUsageFormat.duration(max(0, row.runningSeconds - row.activeSeconds)))")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                        Spacer()
                        Text(EnergyMetrics.formatMemory(max(row.memoryMB, row.peakMemoryMB)))
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.55))
                        NotchEnergyPill(tier: row.energyTier)
                    }
                    .padding(.leading, 36)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(expanded ? 0.08 : 0.04))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - CPU App Inspector (inline Clear Glass drawer)

struct CPUAppInspectorDrawer: View {
    @ObservedObject var model: AppModel
    var app: TopCPUApp
    @AppStorage(ActiveConversationsMonitor.browserTabsDefaultsKey) private var browserTabsEnabled = false

    var body: some View {
        let uptime = model.appUsageLive.rows.first(where: {
            $0.bundleIdentifier == app.bundleIdentifier || $0.name == app.name
        })?.sessionUptimeSeconds ?? 0
        let key = app.actionKey
        let actionState = model.appActionState(for: key)
        let isBrowser = AppWindowProfileService.matchedBrowser(
            name: app.name,
            bundleIdentifier: app.bundleIdentifier
        ) != nil
        let needsEnable = app.supportsWindowProfiles
            && model.inspectorWindowProfiles.isEmpty
            && !model.inspectorProfilesLoading
            && (!model.accessibilityGranted || (isBrowser && !browserTabsEnabled))

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                NotchAppIcon(
                    bundleIdentifier: app.bundleIdentifier,
                    pid: app.primaryPID,
                    name: app.name,
                    size: 26
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(headerMetric(uptime: uptime))
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        model.selectCPUApp(nil)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
                .notchPointingHand()
                .help("Close inspector")
            }

            inspectorPrimaryActions(key: key, state: actionState)

            if model.inspectorProfilesLoading && model.inspectorWindowProfiles.isEmpty {
                Text("Scanning windows…")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.45))
            } else if !model.inspectorWindowProfiles.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    NotchSectionLabel(text: isBrowser ? "Profiles & Windows" : "Open Windows")
                    ForEach(model.inspectorWindowProfiles.prefix(8)) { profile in
                        windowProfileRow(profile)
                    }
                }
            } else if needsEnable {
                enableControlsPill(isBrowser: isBrowser)
            }
        }
        .padding(10)
        .frostedGlassCard(radius: 12)
        .onChange(of: browserTabsEnabled) { _, enabled in
            model.setBrowserTabsEnabled(enabled)
            model.refreshInspectorProfiles(for: app)
        }
        .onAppear {
            if model.inspectorWindowProfiles.isEmpty {
                model.refreshInspectorProfiles(for: app)
            }
        }
    }

    private func headerMetric(uptime: Double) -> String {
        var parts: [String] = [EnergyMetrics.formatMemory(app.memoryMB)]
        if uptime > 30 {
            parts.append("\(AppUsageFormat.duration(uptime)) today")
        }
        parts.append("\(app.energyTier.fullTitle) Energy")
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func inspectorPrimaryActions(key: String, state: AppRowActionState?) -> some View {
        switch state {
        case .switching:
            AppRowProgressPill(label: "Opening…", progress: nil, tone: .focus)
        case .closing(let progress, let stepLabel):
            VStack(alignment: .leading, spacing: 4) {
                AppRowProgressPill(label: stepLabel, progress: progress, tone: .danger)
            }
        case .closed:
            AppRowProgressPill(label: "Closed ✓", progress: 1, tone: .success)
        case .needsAttention(let message):
            Text(message)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.orange.opacity(0.9))
        case .none:
            HStack(spacing: 6) {
                InteractiveActionPill(title: "Switch", tone: .focus, compact: false) {
                    model.switchToApp(
                        key: key,
                        bundleIdentifier: app.bundleIdentifier,
                        pid: app.primaryPID,
                        name: app.name
                    )
                }
                InteractiveActionPill(title: "Quit App", tone: .danger, compact: false) {
                    model.quitApp(
                        key: key,
                        bundleIdentifier: app.bundleIdentifier,
                        pid: app.primaryPID,
                        name: app.name,
                        isGUI: app.isGUI
                    )
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func windowProfileRow(_ profile: AppWindowProfile) -> some View {
        let state = model.windowActionState(for: profile.id)
        let closeLabel = profile.profileName != nil ? "Close Profile" : "Close Window"
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text(profile.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                if let tabs = profile.tabCount {
                    Text("\(tabs) tab\(tabs == 1 ? "" : "s")")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
            Spacer(minLength: 4)
            if let state {
                windowProfileStatus(state)
            } else {
                InteractiveActionPill(title: "Focus", tone: .focus) {
                    model.focusWindowProfile(profile)
                }
                InteractiveActionPill(title: closeLabel, tone: .danger) {
                    model.closeWindowProfile(profile)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
    }

    @ViewBuilder
    private func windowProfileStatus(_ state: AppRowActionState) -> some View {
        switch state {
        case .switching:
            AppRowProgressPill(label: "Focusing…", progress: nil, tone: .focus)
        case .closing(_, let stepLabel):
            AppRowProgressPill(label: stepLabel, progress: nil, tone: .danger)
        case .closed:
            AppRowProgressPill(label: "Closed ✓", progress: 1, tone: .success)
        case .needsAttention(let message):
            Text(message)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.orange.opacity(0.9))
                .lineLimit(1)
        }
    }

    private func enableControlsPill(isBrowser: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "macwindow.on.rectangle")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(NotchPalette.cyan)
            Text("Enable Window/Profile Controls")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
            Spacer(minLength: 4)
            if !model.accessibilityGranted {
                InteractiveActionPill(title: "Accessibility", tone: .accent) {
                    model.requestWindowTitlesAccess()
                    model.refreshInspectorProfiles(for: app)
                }
            }
            if isBrowser && !browserTabsEnabled {
                InteractiveActionPill(title: "Browser Tabs", tone: .accent) {
                    browserTabsEnabled = true
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(Color.white.opacity(0.07))
        )
    }
}

// MARK: - AI

struct NotchAITab: View {
    @ObservedObject var model: AppModel
    @State private var hoveredAgentID: String?
    @AppStorage(ActiveConversationsMonitor.browserTabsDefaultsKey) private var browserTabsEnabled = false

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
        let conversations = Array(model.activeConversations.prefix(4))

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 8) {
                    AIOrbitalVisual(
                        active: !agents.isEmpty,
                        intensity: max(0.12, agents.map(\.cpuPercent).reduce(0, +) / 50)
                    )
                    .frame(width: 48, height: 48)
                    .padding(2) // keep 3D orbital fully inside the header card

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
                                        .frame(width: max(6, proxy.size.width * CGFloat(segment.weight / total)))
                                }
                            }
                        }
                        .frame(height: 10)
                        .padding(.vertical, 1)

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

            activeConversationsSection(conversations)

            NotchOSTipFooter(tip: model.aiOptimizationTip)
        }
        .onChange(of: browserTabsEnabled) { _, enabled in
            model.setBrowserTabsEnabled(enabled)
        }
    }

    private func activeConversationsSection(_ conversations: [ActiveConversation]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                NotchSectionLabel(text: "Active Conversations")
                Text("\(model.activeConversations.count)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                Spacer(minLength: 4)
                if !model.accessibilityGranted {
                    InteractiveActionPill(title: "Window Titles", tone: .accent, compact: true) {
                        model.requestWindowTitlesAccess()
                    }
                }
                if !browserTabsEnabled {
                    InteractiveActionPill(title: "Connect Browser Tabs", tone: .accent, compact: true) {
                        browserTabsEnabled = true
                    }
                }
            }

            if conversations.isEmpty {
                Text("Local sessions appear instantly. Enable Window Titles or Browser Tabs for live jumps.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(conversations) { conversation in
                    ActiveConversationRow(model: model, conversation: conversation, compact: false)
                }
            }
        }
        .padding(8)
        .frostedGlassCard(radius: 12)
    }

    private func shareSegments(_ agents: [AIAgentStatus]) -> [ShareSegment] {
        agents
            .sorted { $0.consumptionShareWeight > $1.consumptionShareWeight }
            .prefix(5)
            .enumerated()
            .map { index, agent in
                ShareSegment(
                    id: agent.id,
                    name: agent.name,
                    weight: agent.consumptionShareWeight,
                    color: NotchPalette.shareColors[index % NotchPalette.shareColors.count]
                )
            }
    }

    private func agentTile(_ agent: AIAgentStatus) -> some View {
        let hovering = hoveredAgentID == agent.id
        let actionState = model.appActionState(for: agent.id)
        let rowLocked = actionState?.locksRow == true
        let runtime = model.aiRuntimeOverlays[agent.id]
        let todaySeconds = runtime?.0 ?? 0
        let weekSeconds = runtime?.1 ?? 0
        let runtimeLabel: String = {
            if todaySeconds >= 60 {
                return "\(AppUsageFormat.duration(todaySeconds)) today"
            }
            if weekSeconds >= 60 {
                return "\(AppUsageFormat.duration(weekSeconds)) / 7d"
            }
            if let started = agent.started {
                let up = Date().timeIntervalSince(started)
                if up >= 60 { return "\(AppUsageFormat.duration(up)) session" }
            }
            return agent.resourceSubtitle
        }()
        return VStack(alignment: .leading, spacing: 6) {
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
                    }
                    Text("\(EnergyMetrics.formatMemory(agent.memoryMB)) · \(runtimeLabel)")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
            }

            agentTileActions(agent: agent, state: actionState)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(hovering || rowLocked ? 0.1 : 0.06))
        )
        .luminousHoverChrome(
            tone: .focus,
            hovering: hovering && !rowLocked,
            enabled: !rowLocked,
            cornerRadius: 10,
            shape: .rounded
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(hovering ? 0 : 0.08), lineWidth: 0.8)
        )
        .opacity(rowLocked ? 0.92 : 1)
        .onHover { isInside in
            hoveredAgentID = isInside ? agent.id : (hoveredAgentID == agent.id ? nil : hoveredAgentID)
        }
        .notchPointingHand(enabled: !rowLocked)
        .animation(.easeOut(duration: 0.16), value: actionState)
    }

    @ViewBuilder
    private func agentTileActions(agent: AIAgentStatus, state: AppRowActionState?) -> some View {
        switch state {
        case .switching:
            AppRowProgressPill(label: "Opening…", progress: nil, tone: .focus)
        case .closing(_, let stepLabel):
            AppRowProgressPill(label: stepLabel, progress: nil, tone: .danger)
        case .closed:
            AppRowProgressPill(label: "Closed ✓", progress: 1, tone: .success)
        case .needsAttention(let message):
            Text(message)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.orange.opacity(0.9))
                .lineLimit(1)
        case .none:
            HStack(spacing: 4) {
                InteractiveActionPill(title: "Switch", tone: .focus) {
                    model.switchToAIAgent(agent)
                }
                InteractiveActionPill(title: "Quit", tone: .danger) {
                    model.quitAIAgent(agent)
                }
            }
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
