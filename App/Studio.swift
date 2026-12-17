import SwiftUI
import ActivityKit
import Darwin

@MainActor @Observable
final class Studio {
    private(set) var vault = Vault()
    var profile: Profile { vault.current }
    var message: String?
    var vpnAvailable = false
    var liveAllowed = false
    var running = false
    var iconAllowed = false
    var currentIcon: String?
    var identifier: String
    private let file = URL.applicationSupportDirectory.appending(path: "profiles.json")
    private var writable = true
    private var ending: Task<Void, Never>?

    init() {
        var info = utsname()
        uname(&info)
        identifier = withUnsafeBytes(of: &info.machine) {
            String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
        }
        #if targetEnvironment(simulator)
        identifier = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? identifier
        #endif
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: file.path) { vault = try Vault.load(file) }
        } catch {
            writable = false
            message = "Speicher nicht lesbar. Änderungen gesperrt: " + error.localizedDescription
        }
    }

    func report(_ operation: () throws -> Void) {
        do { try operation() } catch { message = error.localizedDescription }
    }

    func commit(_ edit: (inout Vault) throws -> Void) {
        guard writable else { message = "Speicher gesperrt."; return }
        report {
            var next = vault
            try edit(&next)
            try next.write(to: file)
            vault = next
            if !active(.island) && running { stop() }
        }
    }

    func binding<T>(_ key: WritableKeyPath<Profile,T>) -> Binding<T> {
        Binding(get: { self.profile[keyPath: key] }, set: { value in
            var next = self.profile
            next[keyPath: key] = value
            self.commit { try $0.replace(next) }
        })
    }

    func supported(_ module: Module) -> Bool {
        switch module {
        case .island: Hardware.hasIsland(identifier) && liveAllowed
        case .icon: iconAllowed
        default: true
        }
    }
    func active(_ module: Module) -> Bool { supported(module) && profile.enabled.contains(module) }
    func toggle(_ module: Module) -> Binding<Bool> {
        Binding(get: { self.active(module) }, set: { on in
            var next = self.profile
            if on { next.enabled.insert(module) } else { next.enabled.remove(module) }
            self.commit { try $0.replace(next) }
        })
    }

    func refresh() {
        vpnAvailable = UIApplication.shared.canOpenURL(URL(string: "localdevvpn://enable")!)
        liveAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
        iconAllowed = UIApplication.shared.supportsAlternateIcons
        currentIcon = UIApplication.shared.alternateIconName
        running = !Activity<Focus>.activities.isEmpty
        if let activity = Activity<Focus>.activities.first {
            if !active(.island) || activity.content.state.end <= Date() { stop() }
            else { schedule(activity) }
        }
    }
    func vpn(_ on: Bool) async {
        let url = URL(string: on ? "localdevvpn://enable" : "localdevvpn://disable")!
        if !vpnAvailable { return }
        if !(await UIApplication.shared.open(url)) { message = "LocalDevVPN konnte nicht geöffnet werden." }
    }
    func applyIcon() async {
        guard iconAllowed else { return }
        do {
            try await UIApplication.shared.setAlternateIconName(active(.icon) ? profile.emblem.alternate : nil)
            currentIcon = UIApplication.shared.alternateIconName
        } catch { message = error.localizedDescription }
    }

    func start() {
        guard active(.island), Activity<Focus>.activities.isEmpty else { refresh(); return }
        report {
            let start = Date()
            let end = start.addingTimeInterval(Double(profile.minutes * 60))
            let activity = try Activity<Focus>.request(
                attributes: Focus(start: start, title: profile.name, symbol: palette.symbol),
                content: ActivityContent(state: Focus.ContentState(end: end), staleDate: end),
                pushType: nil)
            running = true
            schedule(activity)
        }
    }
    private func schedule(_ activity: Activity<Focus>) {
        ending?.cancel()
        ending = Task {
            do { try await Task.sleep(for: .seconds(max(0, activity.content.state.end.timeIntervalSinceNow))) }
            catch { return }
            await activity.end(nil, dismissalPolicy: .immediate)
            running = !Activity<Focus>.activities.isEmpty
        }
    }
    func stop() {
        ending?.cancel()
        let existing = Activity<Focus>.activities
        Task {
            for activity in existing { await activity.end(nil, dismissalPolicy: .immediate) }
            running = !Activity<Focus>.activities.isEmpty
        }
    }

    var palette: Palette { active(.theme) ? profile.palette : .polar }
    var appearance: ColorScheme? {
        guard active(.theme) else { return nil }
        switch profile.surface {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}
