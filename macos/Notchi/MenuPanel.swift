import AppKit
import SwiftUI

struct MenuPanelView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Notchi").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary)
            if model.hasTrack {
                PlayerCard(model: model, style: .menu)
            } else {
                Text("Nothing playing").foregroundStyle(.secondary)
            }
            section("Sound") {
                ForEach(model.outputs.prefix(4)) { device in
                    Button { model.player.selectOutput(id: device.id) } label: {
                        HStack {
                            Image(systemName: device.symbol)
                            Text(device.name).lineLimit(1)
                            Spacer()
                            if device.name == model.outputName { Image(systemName: "checkmark") }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            section("Live Activities") {
                if model.pills.isEmpty { Text("Quiet").foregroundStyle(.secondary) }
                ForEach(model.pills) { pill in
                    Button { model.activities.open(pill.id) } label: {
                        HStack {
                            Image(systemName: pill.symbol)
                            VStack(alignment: .leading) {
                                Text(pill.title).lineLimit(1)
                                Text(pill.detail).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
                HStack {
                    Button("+1 min") { model.activities.addTimer(minutes: 1) }
                    Button("+5 min") { model.activities.addTimer(minutes: 5) }
                    Button("+25 min") { model.activities.addTimer(minutes: 25) }
                }
            }
            section("Portal") {
                Text(model.portalStatus).font(.callout)
                if let progress = model.portalProgress {
                    ProgressView(value: progress)
                }
            }
            section("Day & AI") {
                Text(model.todayOverview.weekdayDate.isEmpty ? TimeFormat.lockDate(Date()) : model.todayOverview.weekdayDate)
                    .font(.callout)
                Text(model.todayOverview.workloadSummary.isEmpty ? "Open Today in the notch" : model.todayOverview.workloadSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let agent = model.activeAIAgents.first {
                    Text("\(agent.name) · \(agent.state)")
                        .font(.caption)
                }
                HStack {
                    Button("Today") { model.openNotchTab(.today) }
                    Button("CPU") { model.openNotchTab(.activity) }
                    Button("AI") { model.openNotchTab(.ai) }
                }
            }
            section("Equalizer") {
                EQChart(points: model.eqResponse).frame(height: 54)
                Text(model.eqStatus).font(.caption).foregroundStyle(.secondary)
                Button("Open equalizer") { model.openSettingsInNotch(page: .media) }
                    .buttonStyle(.plain)
            }
            Divider().opacity(0.3)
            HStack {
                Button("Lock") { model.lockNow(automatic: false) }
                Spacer()
                Button("Settings") { model.openSettingsInNotch() }
                Button("Quit") { NSApp.terminate(nil) }
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(width: 340)
        .foregroundStyle(.white)
        .background(.ultraThinMaterial)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            content()
        }
    }
}

@MainActor
final class MenuPanelController {
    let model: AppModel
    private var panel: NSPanel?

    init(model: AppModel) { self.model = model }

    func toggle(relativeTo button: NSStatusBarButton?) {
        if panel?.isVisible == true {
            panel?.orderOut(nil)
            return
        }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 340, height: 560), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: MenuPanelView(model: model))
        if let button, let window = button.window {
            let rect = window.convertToScreen(button.convert(button.bounds, to: nil))
            let size = panel.frame.size
            panel.setFrameOrigin(NSPoint(x: rect.midX - size.width / 2, y: rect.minY - size.height - 6))
        }
        panel.orderFrontRegardless()
        self.panel = panel
    }
}
