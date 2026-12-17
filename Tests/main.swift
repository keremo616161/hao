import Foundation

func rejects(_ body: () throws -> Void) {
    do { try body(); fatalError("accepted invalid input") } catch {}
}
let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: url) }
var v = Vault()
rejects { try v.undo() }
rejects { try v.restore() }
v.saveBackup()
var p = Profile()
p.name = "Abend"
p.enabled = Set(Module.allCases)
p.minutes = 180
try v.replace(p)
try v.write(to: url)
let reopened = try Vault.load(url)
precondition(reopened == v)
try v.restore()
precondition(v.current == Profile())
try v.undo()
precondition(v.current == p)
try p.encode().write(to: url)
let imported = try Profile.read(url)
precondition(imported == p)
for key in [\Profile.phase, \Profile.minutes, \Profile.version] {
    var bad = p
    bad[keyPath: key] = 181
    rejects { try v.replace(bad) }
    precondition(v.current == p)
}
for name in [" ", "a\nb", String(repeating:"A", count:41)] {
    var bad = p
    bad.name = name
    rejects { _ = try Profile.parse(JSONEncoder().encode(bad)) }
}
rejects { _ = try Profile.parse(Data("{}".utf8)) }
var bytes = try p.encode()
bytes.append(Data(repeating:32,count:65537))
try bytes.write(to:url)
rejects { _ = try Profile.read(url) }
precondition(Hardware.hasIsland("iPhone15,2"))
precondition(!Hardware.hasIsland("iPhone17,5"))
precondition(!Hardware.hasIsland("iPad17,1"))
precondition(!Hardware.hasIsland("future"))
precondition(DeviceModelName.name(for:"iPhone15,2") == "iPhone 14 Pro")
precondition(DeviceModelName.name(for:"future") == "future")
print("PASS: profile, persistence, restore, undo, validation, model lookup, island gating")
