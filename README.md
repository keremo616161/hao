# CustomTweaks

Lokale SwiftUI-App für iPhone und iPad ab iOS bzw. iPadOS 27.0. Kein Jailbreak, Pairing, Server, privates Framework oder VPN für die Grundfunktionen erforderlich.

## Build und Installation

Das Quellarchiv enthält die Projektdefinition für XcodeGen. In einem GitHub-Repository mit dem Projektinhalt im Stammverzeichnis startet der Workflow „CustomTweaks IPA“ per workflow_dispatch oder Push auf main/master. Benötigt wird ein macOS-Runner mit Xcode und iOS-SDK ab 26 (Paketminimum 27.0). Der Workflow bevorzugt stabile Xcode-Versionen, prüft die Swift-Logik, baut App und Widget, kontrolliert die Paketstruktur und stellt dist/CustomTweaks.ipa im Artefakt CustomTweaks-unsigned bereit.

Lokal mit Xcode 26+, installiertem iOS-SDK und XcodeGen im Projektordner `bash Scripts/build.sh` ausführen. Für Installation über Xcode in project.yml PRODUCT_ROOT auf eine eigene eindeutige Bundle-ID setzen, `xcodegen generate` ausführen und CustomTweaks.xcodeproj öffnen. Für beide Targets dasselbe Apple-Team und automatisch verwaltete Signierung auswählen. App und Erweiterung brauchen gültige Profile mit eigenen IDs (Basis und Basis.island). Bei Entwicklungssignatur den Entwicklermodus auf dem Gerät aktivieren. Für signierte IPA aus Xcode das Archiv mit zum Team und zur Verteilung passenden Profilen exportieren. Das CI-Paket selbst hat keine Signatur und lässt sich so nicht installieren.

## Umfang

- Studio steuert SwiftUI-Farben, hell/dunkel, die Statusleiste der App und generierte Hintergrundbilder. PNG über Dateien in Fotos sichern, anschließend in den Systemeinstellungen als Hintergrund wählen. Drei mitgelieferte Symbole nur für CustomTweaks. Änderungen am installierten Symbol separat anwenden.
- Die Dynamic Island zeigt einen lokalen Fokus-Countdown über ActivityKit. Freigabe über bekannte Modellkennung und ActivityKit-Berechtigung. Unbekannte Modelle bleiben deaktiviert. Ablauf setzt die Anzeige auf veraltet. Bei suspendierter App kann das Entfernen bis zum nächsten Vordergrundstart warten. Auf dem iPad bleibt das Island-Modul aus.
- Profile enthalten ausschließlich Einstellungen. JSON-Import maximal 64 KiB, Schema 1. Keine Ausführung importierter Anweisungen. Letzte Änderung umkehrbar, ein lokaler Backup-Slot und beliebig viele exportierte Dateien. Keine Sicherung von Systemdaten. Nicht unterstützte Optionen bleiben im Profil erhalten und sind im Studio unwirksam.
- Geräteübersicht mit uname, UIDevice und öffentlichen Fähigkeitsabfragen. Private MobileGestalt-Werte, Änderungen an fremden Apps, systemweite Statusleiste und Hardware-Freischaltungen sind gesperrt. Entwicklermodus nur mit manuellem Einstellungsweg. Die App fragt keinen vermeintlichen Status ab.
- Die optionalen LocalDevVPN-Schaltflächen übergeben nach Benutzeraktion enable oder disable an den registrierten URL-Handler. iOS garantiert weder die Identität des Handlers noch den Tunnelstatus. Nur mit vertrauenswürdig installiertem LocalDevVPN verwenden. Keine VPN-Berechtigung für CustomTweaks erforderlich.
- Core enthält das Datenmodell, App die Oberfläche und Plattformadapter, Shared die ActivityKit-Attribute, Island das Widget. Zusätzliche Module in Module, Profile, Studio.supported und der jeweiligen Ansicht registrieren. Die drei PNG-Sätze werden beim Build automatisch generiert und lassen sich mit python3 Scripts/icons.py neu erzeugen.

## Lizenz und Referenzprüfung

GNU AGPL v3, siehe LICENSE. CustomTweaks verwendet die unveränderte [Modelltabelle von StikDebug](https://github.com/StikDebug/StikDebug/blob/a70698fb4d720c8dfcbe98b444e28ebfb8fe2b36/StikDebug/Support/DeviceModelName.swift). Bei Weitergabe des Builds den vollständigen zugehörigen Quellcode gemäß Lizenz zugänglich machen.

Alle sechs öffentlichen Repository-APIs waren erreichbar (HTTP 200). Die Angaben sind Dokumentationsbefunde aus README, Lizenzmetadaten und relevanten Dateien, keine eigenen Gerätetests.

| Projekt und geprüfter Stand | Lizenz | Angaben zu iOS 27 und Verwendung |
|---|---|---|
| [Erosion](https://github.com/jailbreakdotparty/Erosion/tree/1c8a35a12ec866aa4e6e2a637b57330f6d839321) | GPL-3.0 | 27.0 bis 27.2.1, 27.3 Beta 1. Sicherheitslückenbasierte Implementierung ausgeschlossen. |
| [ErosionMat](https://github.com/Blitszy/ErosionMat/tree/67fe804599834c396e5be4c77aa0964edf8a1b98) | Keine ausdrückliche Lizenz gefunden | 27.0 Developer Beta 1–4. Keine Übernahme. |
| [WorkTweaks-IOS](https://github.com/madebybabang/WorkTweaks-IOS/tree/2b67a8e7ace442f5948477146b5264d264efc616) | AGPL-3.0 | Standardmethode bis 27.3 Beta 1 laut README. Keine Übernahme von Systemeingriffen. |
| [StikDebug](https://github.com/StikDebug/StikDebug/tree/a70698fb4d720c8dfcbe98b444e28ebfb8fe2b36) | AGPL-3.0 | README ab 17.4, keine ausdrückliche Bestätigung für 27 gefunden. Nur Modellzuordnung übernommen. |
| [LocalDevVPN](https://github.com/jkcoxson/LocalDevVPN/tree/7b4ebe74c42ec05a02f91b44c62c42b1cfd9240d) | StosVPN License mit Zusatzbedingungen | README ab 14, 27 nicht separat bestätigt. URL-Schnittstelle aus LocalDevVPNApp.swift verwendet, kein Code kopiert. Eigenbau der separaten VPN-App erfordert laut Projekt ein bezahltes Entwicklerkonto und VPN-Entitlement. |
| [SideStore](https://github.com/SideStore/SideStore/tree/452e5f97796e8feae1725e7b15f4b1b0923c8a08) | AGPL-3.0 | README ab 14, 27 nicht ausdrücklich bestätigt. Keine Einbindung der Installationsdienste. |

## Teststand

Linux mit Swift 6.1.2: Core kompiliert und Tests/main.swift bestanden. Swift-Parser für App, Shared und Island bestanden. Workflow mit actionlint 1.7.7 geprüft. Reproduktion mit bash Scripts/test.sh bei installiertem Swift. Kein Xcode-Build, keine Apple-Plattform-Typprüfung, kein Simulator- oder Gerätetest. Sämtliche iOS-Integrationen und die Paketierung sind ungetestet.
