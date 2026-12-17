import SwiftUI
import UniformTypeIdentifiers

@main
struct CustomTweaksApp: App {
    @State private var studio = Studio()
    var body: some Scene {
        WindowGroup {
            Dashboard(s: studio)
                .preferredColorScheme(studio.appearance)
                .tint(studio.palette.colors[1])
                .statusBarHidden(studio.active(.status) && studio.profile.hideBar)
        }
    }
}

struct ExportFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .png] }
    let bytes: Data
    init(_ bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw ProfileError.invalid }
        bytes = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

struct Dashboard: View {
    @Bindable var s: Studio
    @Environment(\.scenePhase) private var scene
    @State private var exporting = false
    @State private var importing = false
    @State private var output: ExportFile?
    @State private var kind = UTType.json
    @State private var draft = ""
    @State private var renaming = false
    @State private var overwrite = false
    var art: Artwork { Artwork(palette: s.palette, phase: s.profile.phase) }

    var body: some View {
        TabView {
            Tab("Studio", systemImage: "slider.horizontal.3") {
                NavigationStack {
                    List {
                        hero
                        appearance
                        actions
                    }.navigationTitle("Studio")
                }
            }
            Tab("Profile", systemImage: "square.stack.3d.up") { profiles }
            Tab("Gerät", systemImage: "cpu") { device }
        }
        .onChange(of: scene, initial: true) { _, value in if value == .active { s.refresh() } }
        .fileExporter(isPresented: $exporting, document: output, contentType: kind,
                      defaultFilename: kind == .png ? "CustomTweaks-Wallpaper" : "CustomTweaks") { result in
            if case .failure(let error) = result { s.message = error.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            s.report {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let profile = try Profile.read(url)
                s.commit { try $0.replace(profile) }
            }
        }
        .alert("CustomTweaks", isPresented: Binding(get: { s.message != nil }, set: { if !$0 { s.message = nil } })) {
            Button("OK") { s.message = nil }
        } message: { Text(s.message ?? "") }
    }

    var hero: some View {
        ZStack(alignment: .bottomLeading) {
            if s.active(.wallpaper) { art } else { Rectangle().fill(Color.indigo.gradient) }
            Label(s.profile.name, systemImage: s.palette.symbol)
                .font(.headline).padding().glassEffect(.regular).padding()
        }
        .frame(height: 204).clipShape(.rect(cornerRadius: 28))
        .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
    }

    @ViewBuilder var appearance: some View {
        Section("App-Design") {
            Toggle("Farbschema", isOn: s.toggle(.theme))
            if s.active(.theme) {
                Picker("Palette", selection: s.binding(\.palette)) {
                    ForEach(Palette.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
                Picker("Darstellung", selection: s.binding(\.surface)) {
                    ForEach(Surface.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            }
            Toggle("Statusleiste dieser App", isOn: s.toggle(.status))
            if s.active(.status) { Toggle("Ausblenden", isOn: s.binding(\.hideBar)) }
        }
        Section {
            Toggle("Hintergrundbild", isOn: s.toggle(.wallpaper))
            if s.active(.wallpaper) {
                Stepper("Wellenform · \(s.profile.phase)", value: s.binding(\.phase), in: 0...100, step: 5)
                Button("Als PNG sichern", systemImage: "square.and.arrow.up") {
                    let renderer = ImageRenderer(content: art.frame(width: 2048, height: 2732))
                    renderer.scale = 1
                    guard let data = renderer.uiImage?.pngData() else {
                        s.message = "PNG konnte nicht erstellt werden."; return
                    }
                    export(data, as: .png)
                }
            }
        } footer: { Text("PNG in Fotos sichern und unter Einstellungen → Hintergrundbild auswählen.") }
    }

    @ViewBuilder var actions: some View {
        Section {
            Toggle("Eigenes App-Symbol", isOn: s.toggle(.icon)).disabled(!s.iconAllowed)
            if s.active(.icon) {
                Picker("Symbol", selection: s.binding(\.emblem)) {
                    ForEach(Emblem.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            }
            LabeledContent("Aktuell", value: s.currentIcon ?? "AppIcon")
            Button(s.active(.icon) ? "Symbol anwenden" : "Standard wiederherstellen") {
                Task { await s.applyIcon() }
            }.disabled(!s.iconAllowed || s.currentIcon == (s.active(.icon) ? s.profile.emblem.alternate : nil))
        } footer: { Text("Änderungen am Home-Bildschirm müssen separat bestätigt werden.") }
        Section {
            Toggle("Dynamic Island", isOn: s.toggle(.island)).disabled(!s.supported(.island))
            if s.active(.island) {
                Stepper("Fokus · \(s.profile.minutes) Min.", value: s.binding(\.minutes), in: 1...180)
                    .disabled(s.running)
                Button(s.running ? "Timer beenden" : "Timer starten") {
                    if s.running { s.stop() } else { s.start() }
                }.buttonStyle(.glassProminent)
            }
        } footer: {
            Text(s.supported(.island) ? "Live Activity mit Profilname und Motiv. Nach Ablauf kann die Anzeige bis zur nächsten App-Aktivierung sichtbar bleiben." : "Erfordert ein erkanntes iPhone mit Dynamic Island und erlaubte Live-Aktivitäten.")
        }
    }

    var profiles: some View {
        NavigationStack {
            List {
                Section("Aktives Profil") {
                    Button(s.profile.name, systemImage: "pencil") { draft = s.profile.name; renaming = true }
                    Button("Rückgängig / Wiederholen", systemImage: "arrow.uturn.backward") {
                        s.commit { try $0.undo() }
                    }.disabled(s.vault.previous == nil)
                    Button("Neues Standardprofil") { s.commit { try $0.replace(Profile()) } }
                }
                Section("Lokales Backup") {
                    if let b = s.vault.backup { LabeledContent("Gesichert", value: b.name) }
                    Button("Profil sichern") {
                        if s.vault.backup == nil { s.commit { $0.saveBackup() } } else { overwrite = true }
                    }
                    Button("Wiederherstellen") { s.commit { try $0.restore() } }.disabled(s.vault.backup == nil)
                }
                Section {
                    Button("JSON importieren", systemImage: "square.and.arrow.down") { importing = true }
                    Button("JSON exportieren", systemImage: "square.and.arrow.up") {
                        s.report { export(try s.profile.encode(), as: .json) }
                    }
                } footer: {
                    Text("Import ersetzt das aktive Profil. Backups und Rückgängig betreffen die Konfiguration. App-Symbole separat anwenden. Timer und VPN werden nicht gestartet.")
                }
            }.navigationTitle("Profile")
            .confirmationDialog("Backup ersetzen?", isPresented: $overwrite, titleVisibility: .visible) {
                Button("Ersetzen", role: .destructive) { s.commit { $0.saveBackup() } }
            }
            .alert("Profilname", isPresented: $renaming) {
                TextField("Name", text: $draft)
                Button("Speichern") { s.binding(\.name).wrappedValue = draft }
                Button("Abbrechen", role: .cancel) {}
            }
        }
    }

    var device: some View {
        NavigationStack {
            List {
                Section("Gerät") {
                    LabeledContent("Modell", value: DeviceModelName.name(for: s.identifier))
                    LabeledContent("Kennung", value: s.identifier)
                    LabeledContent(UIDevice.current.systemName, value: UIDevice.current.systemVersion)
                }
                Section {
                    LabeledContent("Dynamic Island", value: Hardware.hasIsland(s.identifier) ? "Erkannt" : "Nicht erkannt")
                    LabeledContent("Live-Aktivitäten", value: s.liveAllowed ? "Erlaubt" : "Gesperrt")
                    LabeledContent("Alternative Icons", value: s.iconAllowed ? "Verfügbar" : "Gesperrt")
                    LabeledContent("Systemdesign ändern", value: "Gesperrt")
                } header: { Text("MobileGestalt · Kompatibilität") } footer: {
                    Text("Modellliste und öffentliche APIs. Kein Zugriff auf private MobileGestalt-Werte oder Systemdateien.")
                }
                Section("Entwicklermodus") {
                    Text("Für Entwicklungssignaturen manuell prüfen unter Einstellungen → Datenschutz & Sicherheit → Entwicklermodus. iOS erlaubt dieser App weder Statusabfrage noch Umschalten.")
                }
                Section {
                    Button("Verbindung anfordern") { Task { await s.vpn(true) } }.disabled(!s.vpnAvailable)
                    Button("Trennung anfordern") { Task { await s.vpn(false) } }.disabled(!s.vpnAvailable)
                } header: { Text("LocalDevVPN") } footer: {
                    Text(s.vpnAvailable ? "Übergabe an die installierte App. Verbindungsstatus dort prüfen." : "Kein Handler für localdevvpn gefunden.")
                }
                Section("Teststatus") {
                    Text("Ungetestet auf iOS und iPadOS: Oberfläche, Dateidialoge, Geräteerkennung, Icons, Statusleiste, PNG, Live-Aktivitäten und VPN-Übergabe.")
                    Text("Modellliste aus StikDebug · GNU AGPL v3. Lizenz im App-Bundle.")
                }
            }.navigationTitle("Kompatibilität")
        }
    }

    func export(_ data: Data, as type: UTType) {
        kind = type
        output = ExportFile(data)
        exporting = true
    }
}
