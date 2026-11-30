import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var ordnerKanal: FlutterMethodChannel?

  override func awakeFromNib() {
    // 4.2.0: Dauerhafte Ordnerfreigaben (gemeinsamer Datenordner) einlösen –
    // wie in Kleingartenverwaltung und Gartenvergabe. Seit 4.3.1 im
    // Hintergrund, damit ein nicht erreichbares NAS den Start nie aufhält.
    OrdnerZugriff.stelleAlleWiederHer()

    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // Mindestgroesse, damit z. B. der Button "App starten" immer sichtbar ist.
    self.minSize = NSSize(width: 800, height: 760)

    // Position und Groesse beim letzten Beenden merken und wiederherstellen.
    let frameName = "GartenbegehungMainWindow"
    if !self.setFrameUsingName(frameName) {
      // Erster Start: grosszuegige Standardgroesse, mittig auf dem Bildschirm.
      let visible = (self.screen ?? NSScreen.main)?.visibleFrame
        ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
      let width = min(1200, visible.width * 0.9)
      let height = min(900, visible.height * 0.92)
      let x = visible.origin.x + (visible.width - width) / 2
      let y = visible.origin.y + (visible.height - height) / 2
      self.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
    }
    self.setFrameAutosaveName(frameName)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let kanal = FlutterMethodChannel(
      name: "svg/ordner",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    kanal.setMethodCallHandler { call, result in
      let argumente = call.arguments as? [String: Any]
      let pfad = argumente?["pfad"] as? String ?? ""
      switch call.method {
      case "merke":
        result(OrdnerZugriff.merke(pfad: pfad))
      case "verbinden":
        // Lesezeichen neu auflösen und Zugriff erneut starten (im
        // Hintergrund, die Oberfläche wartet nie auf ein NAS).
        OrdnerZugriff.warteschlange.async {
          let status = OrdnerZugriff.verbinde(pfad: pfad)
          DispatchQueue.main.async { result(status) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    ordnerKanal = kanal

    super.awakeFromNib()
  }
}

/// Merkt sich vom Nutzer gewählte Ordner als Security-Scoped Bookmarks,
/// damit die App-Sandbox den Zugriff nach einem Neustart wieder erlaubt.
/// Übernommen aus der Kleingartenverwaltung (5.0.9).
enum OrdnerZugriff {
  private static let schluessel = "svg_ordner_lesezeichen"

  /// Alle Zugriffe laufen nacheinander auf einer eigenen Warteschlange, damit
  /// ein langsames oder hängendes NAS die Oberfläche nie blockiert.
  static let warteschlange = DispatchQueue(label: "svg.ordnerzugriff")

  /// Pfad des gemerkten Ordners -> URL mit laufendem Zugriff.
  private static var aktiv: [String: URL] = [:]

  /// Beim Start: alle gemerkten Ordner im Hintergrund wieder freigeben.
  static func stelleAlleWiederHer() {
    warteschlange.async {
      let gespeichert =
        UserDefaults.standard.dictionary(forKey: OrdnerZugriff.schluessel)
        as? [String: Data] ?? [:]
      for pfad in gespeichert.keys {
        _ = OrdnerZugriff.verbinde(pfad: pfad)
      }
    }
  }

  /// Löst das Lesezeichen für [pfad] (oder für einen übergeordneten Ordner)
  /// mit „withoutUI“ und „withoutMounting“ auf, damit macOS keine Meldung
  /// „Beim Verbinden mit dem Server … ist ein Fehler aufgetreten“ zeigt, und
  /// startet den Zugriff erneut. Ein Lesezeichen, das sich nicht auflösen
  /// lässt (NAS gerade nicht verbunden), wird nie gelöscht.
  /// Ergebnis: "ok", "keinLesezeichen" oder "nichtAufloesbar".
  /// Nur auf [warteschlange] aufrufen.
  static func verbinde(pfad: String) -> String {
    var gespeichert =
      UserDefaults.standard.dictionary(forKey: schluessel) as? [String: Data] ?? [:]
    let treffer: String?
    if gespeichert[pfad] != nil {
      treffer = pfad
    } else {
      treffer = gespeichert.keys
        .filter { pfad.hasPrefix($0.hasSuffix("/") ? $0 : $0 + "/") }
        .max(by: { $0.count < $1.count })
    }
    guard let key = treffer, let daten = gespeichert[key] else { return "keinLesezeichen" }

    // Einen früheren Zugriff beenden: War der Server inzwischen weg und kam
    // wieder, ist er nicht mehr gültig.
    if let alt = aktiv[key] {
      alt.stopAccessingSecurityScopedResource()
      aktiv[key] = nil
    }
    var veraltet = false
    guard let url = try? URL(
      resolvingBookmarkData: daten,
      options: [.withSecurityScope, .withoutUI, .withoutMounting],
      relativeTo: nil,
      bookmarkDataIsStale: &veraltet)
    else { return "nichtAufloesbar" }
    guard url.startAccessingSecurityScopedResource() else { return "nichtAufloesbar" }
    aktiv[key] = url
    if veraltet,
      let neu = try? url.bookmarkData(
        options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    {
      gespeichert[key] = neu
      UserDefaults.standard.set(gespeichert, forKey: schluessel)
    }
    return "ok"
  }

  static func merke(pfad: String) -> Bool {
    guard !pfad.isEmpty else { return false }
    let url = URL(fileURLWithPath: pfad, isDirectory: true)
    guard
      let daten = try? url.bookmarkData(
        options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    else { return false }
    warteschlange.async {
      var gespeichert =
        UserDefaults.standard.dictionary(forKey: OrdnerZugriff.schluessel)
        as? [String: Data] ?? [:]
      gespeichert[pfad] = daten
      UserDefaults.standard.set(gespeichert, forKey: OrdnerZugriff.schluessel)
    }
    return true
  }
}
