import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var ordnerKanal: FlutterMethodChannel?

  override func awakeFromNib() {
    // 4.2.0: Dauerhafte Ordnerfreigaben (gemeinsamer Datenordner) vor dem
    // Start der App einlösen – wie in Kleingartenverwaltung und Gartenvergabe.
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
  private static var aktiv: [URL] = []

  static func stelleAlleWiederHer() {
    let gespeichert = UserDefaults.standard.dictionary(forKey: schluessel) as? [String: Data] ?? [:]
    var aktualisiert = gespeichert
    for (pfad, daten) in gespeichert {
      var veraltet = false
      guard let url = try? URL(
        resolvingBookmarkData: daten,
        options: [.withSecurityScope, .withoutUI, .withoutMounting],
        relativeTo: nil,
        bookmarkDataIsStale: &veraltet)
      else { continue }  // z. B. NAS gerade nicht verbunden: Lesezeichen behalten
      if url.startAccessingSecurityScopedResource() {
        aktiv.append(url)
      }
      if veraltet,
        let neu = try? url.bookmarkData(
          options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
      {
        aktualisiert[pfad] = neu
      }
    }
    UserDefaults.standard.set(aktualisiert, forKey: schluessel)
  }

  static func merke(pfad: String) -> Bool {
    guard !pfad.isEmpty else { return false }
    let url = URL(fileURLWithPath: pfad, isDirectory: true)
    guard
      let daten = try? url.bookmarkData(
        options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    else { return false }
    var gespeichert = UserDefaults.standard.dictionary(forKey: schluessel) as? [String: Data] ?? [:]
    gespeichert[pfad] = daten
    UserDefaults.standard.set(gespeichert, forKey: schluessel)
    return true
  }
}
