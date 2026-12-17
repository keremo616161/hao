import Foundation

enum Palette: String, Codable, CaseIterable {
    case polar = "Polar", lava = "Lava", iris = "Iris"
}
enum Surface: String, Codable, CaseIterable {
    case system = "Automatisch", light = "Hell", dark = "Dunkel"
}
enum Emblem: String, Codable, CaseIterable {
    case standard = "AppIcon", ember = "Ember", violet = "Violet"
    var alternate: String? { self == .standard ? nil : rawValue }
}
enum Module: String, Codable, CaseIterable {
    case theme, wallpaper, status, island, icon
}
struct Profile: Codable, Equatable {
    var version = 1
    var name = "Nordlicht"
    var enabled: Set<Module> = [.theme, .wallpaper]
    var palette = Palette.polar
    var surface = Surface.system
    var phase = 35
    var hideBar = true
    var minutes = 25
    var emblem = Emblem.violet

    func checked() throws -> Self {
        guard version == 1, (0...100).contains(phase), (1...180).contains(minutes),
              (1...40).contains(name.count), !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              name.rangeOfCharacter(from: .controlCharacters) == nil else { throw ProfileError.invalid }
        return self
    }
    static func parse(_ data: Data) throws -> Self {
        guard data.count <= 65536 else { throw ProfileError.invalid }
        return try JSONDecoder().decode(Self.self, from: data).checked()
    }
    static func read(_ url: URL) throws -> Self {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        return try parse(handle.read(upToCount: 65537) ?? Data())
    }
    func encode() throws -> Data { try JSONEncoder().encode(checked()) }
}

enum ProfileError: LocalizedError {
    case invalid, missing
    var errorDescription: String? {
        switch self {
        case .invalid: "Ungültiges Profil. Prüfe Version, Namen und Werte."
        case .missing: "Kein gespeicherter Stand verfügbar."
        }
    }
}

struct Vault: Codable, Equatable {
    private(set) var current = Profile()
    private(set) var previous: Profile?
    private(set) var backup: Profile?

    mutating func replace(_ profile: Profile) throws {
        guard current != profile else { return }
        let valid = try profile.checked()
        previous = current
        current = valid
    }
    mutating func saveBackup() { backup = current }
    mutating func restore() throws {
        guard let backup else { throw ProfileError.missing }
        try replace(backup)
    }
    mutating func undo() throws {
        guard let previous else { throw ProfileError.missing }
        try replace(previous)
    }
    func write(to url: URL) throws {
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
    static func load(_ url: URL) throws -> Self {
        let value = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        _ = try value.current.checked()
        _ = try value.previous?.checked()
        _ = try value.backup?.checked()
        return value
    }
}

enum Hardware {
    static func hasIsland(_ id: String) -> Bool {
        ["iPhone15,2","iPhone15,3","iPhone15,4","iPhone15,5","iPhone16,1","iPhone16,2",
         "iPhone17,1","iPhone17,2","iPhone17,3","iPhone17,4","iPhone18,1","iPhone18,2",
         "iPhone18,3","iPhone18,4","iPhone19,2","iPhone19,3","iPhone19,7"].contains(id)
    }
}
