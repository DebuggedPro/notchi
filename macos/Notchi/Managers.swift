import AppKit
import Foundation
import IOKit

@MainActor
final class UpdateManager: ObservableObject {
    @Published var status = "This build does not contact an update server."
    @Published var notes = ""

    func check(urlString: String) async {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme == "https" else {
            status = "Add an https manifest URL to check for updates."
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)
            notes = manifest.notes
            if manifest.version.compare(BuildInfo.version, options: .numeric) == .orderedDescending {
                status = "\(manifest.version) is listed. \(manifest.notes)"
            } else {
                status = "You are on \(BuildInfo.version). The manifest says \(manifest.version)."
            }
        } catch {
            status = error.localizedDescription
        }
    }

    func installIntoApplications() -> String {
        let bundle = Bundle.main.bundleURL
        guard bundle.pathExtension == "app" else { return "Run the built app bundle to copy it into Applications." }
        let destination = URL(fileURLWithPath: "/Applications").appendingPathComponent(bundle.lastPathComponent)
        if bundle.standardizedFileURL == destination.standardizedFileURL {
            return "Already running from Applications."
        }
        do {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: bundle, to: destination)
            return "Copied to \(destination.path)."
        } catch {
            return "Could not copy into Applications (\(error.localizedDescription)). Drag the app there yourself."
        }
    }
}

struct UpdateManifest: Codable {
    var version: String
    var notes: String
}

@MainActor
final class LicenseBook: ObservableObject {
    @Published private(set) var devices: [LicenseDevice] = []
    let thisMac: String
    private let url: URL

    init() {
        thisMac = Self.platformUUID()
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Notchi", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("devices.json")
        if let data = try? Data(contentsOf: url), let decoded = try? JSONDecoder().decode([LicenseDevice].self, from: data) {
            devices = decoded
        }
    }

    func addThisMac() -> String {
        if devices.contains(where: { $0.id == thisMac }) { return "This Mac is already on the list." }
        guard devices.count < 3 else { return "The local list holds 3 Macs. Remove one first. This does not contact a license server." }
        devices.append(LicenseDevice(id: thisMac, name: Host.current().localizedName ?? "Mac", added: Date()))
        persist()
        return "Added this Mac. Features stay available either way."
    }

    func remove(_ id: String) {
        devices.removeAll { $0.id == id }
        persist()
    }

    func exportData() -> Data { (try? JSONEncoder().encode(devices)) ?? Data() }

    func importData(_ data: Data) -> String {
        guard let decoded = try? JSONDecoder().decode([LicenseDevice].self, from: data) else { return "That file is not a device list." }
        devices = Array(decoded.prefix(3))
        persist()
        return "Imported \(devices.count) device\(devices.count == 1 ? "" : "s")."
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(devices) {
            try? data.write(to: url)
        }
    }

    private static func platformUUID() -> String {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        defer { if service != 0 { IOObjectRelease(service) } }
        guard service != 0,
              let unmanaged = IORegistryEntryCreateCFProperty(service, "IOPlatformUUID" as CFString, kCFAllocatorDefault, 0) else {
            return Host.current().localizedName ?? UUID().uuidString
        }
        return (unmanaged.takeRetainedValue() as? String) ?? UUID().uuidString
    }
}

struct LicenseDevice: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var added: Date
}

enum DiagnosticsSampler {
    static func memoryMB() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return Double(info.resident_size) / 1_048_576
    }

    static func cpuPercent(previous: inout (TimeInterval, TimeInterval)?) -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        let used = Double(info.user_time.seconds) + Double(info.user_time.microseconds) / 1_000_000
            + Double(info.system_time.seconds) + Double(info.system_time.microseconds) / 1_000_000
        let now = Date().timeIntervalSinceReferenceDate
        defer { previous = (now, used) }
        guard let previous else { return 0 }
        let deltaWall = max(0.001, now - previous.0)
        return min(400, max(0, (used - previous.1) / deltaWall * 100))
    }
}
