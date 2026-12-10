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

    // Mindestgroesse (einheitlich in allen vier Apps).
    self.minSize = NSSize(width: 900, height: 640)

    // Position und Groesse beim letzten Beenden merken und wiederherstellen.
    let frameName = "VereinsbegehungMainWindow"
    if !self.setFrameUsingName(frameName) {
      // Erster Start: grosszuegige Standardgroesse, mittig auf dem Bildschirm.
      let visible = (self.screen ?? NSScreen.main)?.visibleFrame
        ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
      let width = min(1280, visible.width * 0.9)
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
      case "vergiss":
        result(OrdnerZugriff.vergissAlle())
      case "verbinden":
        // Lesezeichen im Hintergrund einlösen (ohne Meldung von macOS) und den
        // Zugriff neu starten. „einhaengen“ = false: ein nicht verbundenes
        // Netzlaufwerk wird nicht eingehängt; true: es wird still eingehängt.
        let einhaengen = argumente?["einhaengen"] as? Bool ?? false
        DispatchQueue.global(qos: .userInitiated).async {
          let antwort = OrdnerZugriff.verbinde(pfad: pfad, einhaengen: einhaengen)
          DispatchQueue.main.async { result(antwort) }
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
/// Übernommen aus der Kleingartenverwaltung (5.0.9); seit 4.3.1 mit der
/// Neuverbindung wie in der Verwaltung (erst ohne, dann mit stillem Einhängen).
enum OrdnerZugriff {
  private static let schluessel = "svg_ordner_lesezeichen"
  private static let sperre = NSLock()
  private static var einhaengenLaeuft = false

  /// Pfad des gemerkten Ordners -> URL mit laufendem Zugriff (geschützt durch
  /// [sperre]).
  private static var aktiv: [String: URL] = [:]

  /// Beim Start: alle gemerkten Ordner im Hintergrund ohne Einhängen
  /// freigeben (ein nicht erreichbares NAS hält den Start nie auf).
  static func stelleAlleWiederHer() {
    DispatchQueue.global(qos: .userInitiated).async {
      let gespeichert =
        UserDefaults.standard.dictionary(forKey: OrdnerZugriff.schluessel)
        as? [String: Data] ?? [:]
      for pfad in gespeichert.keys {
        _ = OrdnerZugriff.verbinde(pfad: pfad, einhaengen: false)
      }
    }
  }

  /// Löst das Lesezeichen für [pfad] (oder für einen übergeordneten Ordner)
  /// ohne Meldung von macOS („withoutUI“) auf und startet den Zugriff neu.
  /// [einhaengen] = false: „withoutMounting“, ein nicht verbundenes
  /// Netzlaufwerk wird nicht eingehängt. true: es wird still eingehängt.
  /// Ein Lesezeichen, das sich nicht auflösen lässt, wird nie gelöscht.
  /// Antwort: status ("ok" = aufgelöst, "keinLesezeichen", "nichtAufloesbar"),
  /// pfad (aufgelöster Pfad, kann vom gespeicherten abweichen), zugriff, fehler.
  /// Name des Laufwerks ohne „-1“, „-2“ … am Ende: „/Volumes/Cloud 113-1/x“
  /// → („Cloud 113“, „/x“). Nil für Pfade außerhalb von /Volumes.
  static func laufwerk(_ pfad: String) -> (name: String, rest: String)? {
    guard pfad.hasPrefix("/Volumes/") else { return nil }
    let ohne = String(pfad.dropFirst("/Volumes/".count))
    let teile = ohne.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
    guard let erster = teile.first, !erster.isEmpty else { return nil }
    var name = String(erster)
    if let r = name.range(of: "-[0-9]+$", options: .regularExpression) {
      name.removeSubrange(r)
    }
    let rest = teile.count > 1 ? "/" + teile[1] : ""
    return (name, rest.hasSuffix("/") ? String(rest.dropLast()) : rest)
  }

  static func verbinde(pfad: String, einhaengen: Bool, ausweichen: Bool = true) -> [String: Any] {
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
    guard let key = treffer, let daten = gespeichert[key] else {
      // Kein Lesezeichen unter diesem Pfad: evtl. unter dem gleichnamigen
      // Laufwerk gespeichert („Cloud 113“ ↔ „Cloud 113-1“).
      if ausweichen, let eigen = laufwerk(pfad) {
        for anderer in gespeichert.keys {
          guard let l = laufwerk(anderer), l.name == eigen.name, l.rest == eigen.rest else { continue }
          let r = verbinde(pfad: anderer, einhaengen: einhaengen, ausweichen: false)
          if (r["status"] as? String) == "ok" { return r }
        }
      }
      return ["status": "keinLesezeichen"]
    }

    // Das Ausweichen (ausweichen: false) läuft innerhalb des äußeren Aufrufs,
    // der die Sperre schon hält.
    let sperreHalten = einhaengen && ausweichen
    if sperreHalten {
      sperre.lock()
      if einhaengenLaeuft {
        sperre.unlock()
        return ["status": "nichtAufloesbar", "fehler": "Das Einhängen läuft bereits."]
      }
      einhaengenLaeuft = true
      sperre.unlock()
    }
    defer {
      if sperreHalten {
        sperre.lock()
        einhaengenLaeuft = false
        sperre.unlock()
      }
    }

    var optionen: URL.BookmarkResolutionOptions = [.withSecurityScope, .withoutUI]
    if !einhaengen { optionen.insert(.withoutMounting) }
    var veraltet = false
    let url: URL
    do {
      url = try URL(
        resolvingBookmarkData: daten, options: optionen, relativeTo: nil,
        bookmarkDataIsStale: &veraltet)
    } catch {
      // 06.12.2026: macOS hat das Laufwerk evtl. unter anderem Namen neu
      // eingehängt („Cloud 113“ ↔ „Cloud 113-1“). Dann die Freigabe desselben
      // Ordners auf dem gleichnamigen Laufwerk versuchen.
      if ausweichen, let eigen = laufwerk(key) {
        for anderer in gespeichert.keys where anderer != key {
          guard let l = laufwerk(anderer), l.name == eigen.name, l.rest == eigen.rest else { continue }
          let r = verbinde(pfad: anderer, einhaengen: einhaengen, ausweichen: false)
          if (r["status"] as? String) == "ok" { return r }
        }
      }
      return ["status": "nichtAufloesbar", "fehler": error.localizedDescription]
    }
    let zugriff = url.startAccessingSecurityScopedResource()
    sperre.lock()
    if zugriff {
      if let alt = aktiv[key] { alt.stopAccessingSecurityScopedResource() }
      aktiv[key] = url
    }
    sperre.unlock()
    var antwort: [String: Any] = ["status": "ok", "pfad": url.path, "zugriff": zugriff]
    if !zugriff { antwort["fehler"] = "Der Zugriff ließ sich nicht starten." }
    if veraltet || url.path != key,
      let neu = try? url.bookmarkData(
        options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    {
      if veraltet { gespeichert[key] = neu }
      // Unter dem neuen Pfad ebenfalls merken, damit der nächste Start ihn findet.
      if url.path != key { gespeichert[url.path] = neu }
      UserDefaults.standard.set(gespeichert, forKey: schluessel)
    }
    return antwort
  }

  /// „Gerät leeren“: beendet den Zugriff auf alle gemerkten Ordner und
  /// löscht die Lesezeichen. Die Ordner selbst bleiben unverändert.
  static func vergissAlle() -> Bool {
    sperre.lock()
    for (_, url) in aktiv { url.stopAccessingSecurityScopedResource() }
    aktiv.removeAll()
    sperre.unlock()
    UserDefaults.standard.removeObject(forKey: schluessel)
    return true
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
