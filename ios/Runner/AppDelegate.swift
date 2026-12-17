import Flutter
import UIKit

/// iPad/iPhone – in allen vier Apps gleich (17.12.2026).
///
/// Wählt man in der Dateien-App einen Ordner (z. B. die SMB-Freigabe der NAS),
/// gibt iOS der App den Zugriff nur bis zum Beenden. Danach kennt die App noch
/// den Pfad, jeder Zugriff endet aber mit „Operation not permitted“. Darum
/// wird beim Wählen ein Lesezeichen angelegt und bei jedem Start bzw. vor jedem
/// Verbinden neu eingelöst – wie auf dem Mac. Der Pfad einer SMB-Freigabe
/// (…/smbclientd/<Kennung>/…) ändert sich bei jeder neuen Verbindung; das
/// Lesezeichen findet den Ordner trotzdem und liefert den neuen Pfad.
///
/// Kanäle (dieselben Namen und Antworten wie auf dem Mac):
/// - „svg/ordner“: liste (alle vier Apps) – Inhalt eines Ordners, wenn iOS das
///   Auflisten aus Dart verweigert (svg_datenordner: SvgOrdnerListe);
///   merke, vergiss, verbinden (Antwort Map), verbinde (Antwort: aufgelöster
///   Pfad oder "") für Gartenbegehung und Gartenvergabe.
/// - „kassenbuch/datenordner“ (Kassenbuch): anlegen, aufloesen.
/// - „kgv/ordner“ (Kleingartenverwaltung): anlegen, freigeben.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var kanaele: [FlutterMethodChannel] = []

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    OrdnerZugriff.stelleAlleWiederHer()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SvgOrdnerZugriff") else { return }
    let messenger = registrar.messenger()
    let hintergrund = DispatchQueue.global(qos: .userInitiated)

    func antworte(_ result: @escaping FlutterResult, _ arbeit: @escaping () -> Any?) {
      hintergrund.async {
        let a = arbeit()
        DispatchQueue.main.async { result(a) }
      }
    }

    let svg = FlutterMethodChannel(name: "svg/ordner", binaryMessenger: messenger)
    svg.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      let pfad = args["pfad"] as? String ?? ""
      let einhaengen = args["einhaengen"] as? Bool ?? false
      switch call.method {
      case "merke": antworte(result) { OrdnerZugriff.merke(pfad: pfad) }
      case "vergiss": result(OrdnerZugriff.vergissAlle())
      case "verbinden": antworte(result) { OrdnerZugriff.verbinde(pfad: pfad, einhaengen: einhaengen) }
      case "liste":
        let rekursiv = args["rekursiv"] as? Bool ?? true
        antworte(result) { OrdnerZugriff.liste(pfad: pfad, rekursiv: rekursiv) }
      case "verbinde":
        antworte(result) {
          let r = OrdnerZugriff.verbinde(pfad: pfad, einhaengen: einhaengen)
          return (r["status"] as? String) == "ok" ? (r["pfad"] as? String ?? "") : ""
        }
      default: result(FlutterMethodNotImplemented)
      }
    }

    let kb = FlutterMethodChannel(name: "kassenbuch/datenordner", binaryMessenger: messenger)
    kb.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "anlegen":
        let pfad = args["pfad"] as? String ?? ""
        antworte(result) { Lesezeichen.anlegen(pfad: pfad) }
      case "aufloesen":
        let b64 = args["lesezeichen"] as? String ?? ""
        let einhaengen = args["einhaengen"] as? Bool ?? false
        antworte(result) { Lesezeichen.aufloesen(b64, einhaengen: einhaengen) }
      default: result(FlutterMethodNotImplemented)
      }
    }

    let kgv = FlutterMethodChannel(name: "kgv/ordner", binaryMessenger: messenger)
    kgv.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "anlegen":
        let pfad = args["pfad"] as? String ?? ""
        antworte(result) {
          var r = Lesezeichen.anlegen(pfad: pfad)
          r["ok"] = r["fehler"] == nil
          return r
        }
      case "freigeben":
        let b64 = args["lesezeichen"] as? String ?? ""
        let einhaengen = args["einhaengen"] as? Bool ?? false
        antworte(result) {
          var r = Lesezeichen.aufloesen(b64, einhaengen: einhaengen)
          let ok = r["fehler"] == nil && (r["erreichbar"] as? Bool ?? false)
          r["ok"] = ok
          if !ok { r["grund"] = r["fehler"] == nil ? "nichtErreichbar" : "nichtAufloesbar" }
          return r
        }
      default: result(FlutterMethodNotImplemented)
      }
    }
    kanaele = [svg, kb, kgv]
  }
}

/// Lesezeichen als Base64-Text, den die App selbst speichert
/// (Kassenbuch, Kleingartenverwaltung).
enum Lesezeichen {
  private static let sperre = NSLock()
  private static var offen: URL?

  /// Genau eine offene Freigabe: die alte schließen, die neue öffnen.
  private static func oeffnen(_ url: URL) {
    sperre.lock()
    defer { sperre.unlock() }
    if let alt = offen { alt.stopAccessingSecurityScopedResource() }
    offen = url.startAccessingSecurityScopedResource() ? url : nil
  }

  /// Antwort: ["pfad", "erreichbar", "neu"?] oder ["fehler"]. Ein nicht
  /// auflösbares Lesezeichen gilt als „nicht erreichbar“ und bleibt gespeichert.
  static func aufloesen(_ b64: String, einhaengen: Bool) -> [String: Any] {
    guard let daten = Data(base64Encoded: b64) else { return ["fehler": "Lesezeichen fehlt"] }
    var optionen: URL.BookmarkResolutionOptions = [.withoutUI]
    if !einhaengen { optionen.insert(.withoutMounting) }
    do {
      var veraltet = false
      let url = try URL(
        resolvingBookmarkData: daten, options: optionen, relativeTo: nil,
        bookmarkDataIsStale: &veraltet)
      oeffnen(url)
      let erreichbar = (try? url.checkResourceIsReachable()) ?? false
      var antwort: [String: Any] = ["pfad": url.path, "erreichbar": erreichbar]
      if veraltet && erreichbar,
        let neu = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
      {
        antwort["neu"] = neu.base64EncodedString()
      }
      return antwort
    } catch {
      return ["fehler": error.localizedDescription]
    }
  }

  /// Frisch gewählter Ordner: Die Freigabe aus der Ordnerauswahl läuft noch,
  /// daher lässt sich jetzt ein Lesezeichen anlegen.
  static func anlegen(pfad: String) -> [String: Any] {
    guard !pfad.isEmpty else { return ["fehler": "Pfad fehlt"] }
    let url = URL(fileURLWithPath: pfad, isDirectory: true)
    _ = url.startAccessingSecurityScopedResource()
    do {
      let daten = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
      var antwort = aufloesen(daten.base64EncodedString(), einhaengen: true)
      antwort["lesezeichen"] = daten.base64EncodedString()
      return antwort
    } catch {
      return ["fehler": error.localizedDescription]
    }
  }
}

/// Lesezeichen in den Einstellungen des Geräts, je Pfad
/// (Gartenbegehung, Gartenvergabe).
enum OrdnerZugriff {
  private static let schluessel = "svg_ordner_lesezeichen"
  private static let sperre = NSLock()
  private static var aktiv: [String: URL] = [:]

  static func stelleAlleWiederHer() {
    DispatchQueue.global(qos: .userInitiated).async {
      let gespeichert =
        UserDefaults.standard.dictionary(forKey: schluessel) as? [String: Data] ?? [:]
      for pfad in gespeichert.keys {
        _ = verbinde(pfad: pfad, einhaengen: false)
      }
    }
  }

  /// Antwort: status ("ok", "keinLesezeichen", "nichtAufloesbar"),
  /// pfad (aufgelöst), zugriff, fehler.
  static func verbinde(pfad: String, einhaengen: Bool) -> [String: Any] {
    var gespeichert =
      UserDefaults.standard.dictionary(forKey: schluessel) as? [String: Data] ?? [:]
    // Vergleich ohne die Kennung der SMB-Verbindung: Das Lesezeichen gilt
    // auch, wenn sich der Pfad seit dem Wählen geändert hat.
    let gesucht = ohneKennung(pfad)
    var treffer: String? = gespeichert[pfad] != nil ? pfad : nil
    if treffer == nil {
      treffer = gespeichert.keys.first { ohneKennung($0) == gesucht }
    }
    if treffer == nil {
      treffer = gespeichert.keys
        .filter {
          let k = ohneKennung($0)
          return gesucht.hasPrefix(k.hasSuffix("/") ? k : k + "/")
        }
        .max(by: { $0.count < $1.count })
    }
    guard let k = treffer, let daten = gespeichert[k] else { return ["status": "keinLesezeichen"] }

    var optionen: URL.BookmarkResolutionOptions = [.withoutUI]
    if !einhaengen { optionen.insert(.withoutMounting) }
    var veraltet = false
    let url: URL
    do {
      url = try URL(
        resolvingBookmarkData: daten, options: optionen, relativeTo: nil,
        bookmarkDataIsStale: &veraltet)
    } catch {
      return ["status": "nichtAufloesbar", "fehler": error.localizedDescription]
    }
    let zugriff = url.startAccessingSecurityScopedResource()
    sperre.lock()
    if zugriff {
      if let alt = aktiv[k] { alt.stopAccessingSecurityScopedResource() }
      aktiv[k] = url
    }
    sperre.unlock()
    var antwort: [String: Any] = ["status": "ok", "pfad": url.path, "zugriff": zugriff]
    if !zugriff { antwort["fehler"] = "Der Zugriff ließ sich nicht starten." }
    if veraltet || url.path != k,
      let neu = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
    {
      gespeichert.removeValue(forKey: k)
      gespeichert[url.path] = neu
      UserDefaults.standard.set(gespeichert, forKey: schluessel)
      sperre.lock()
      if let u = aktiv.removeValue(forKey: k) { aktiv[url.path] = u }
      sperre.unlock()
    }
    return antwort
  }

  /// Dateien und Ordner in [pfad] (Pfade relativ zu [pfad]), über NSFileCoordinator und
  /// FileManager. Auf einer SMB-Freigabe aus der Dateien-App verweigert iOS das
  /// Auflisten mit opendir („Operation not permitted“), obwohl Lesen und
  /// Schreiben gehen; die Dateien-App selbst zeigt den Ordner.
  /// Antwort: ["dateien": [String], "ordner": [String]] oder ["fehler": String].
  static func liste(pfad: String, rekursiv: Bool) -> [String: Any] {
    sperre.lock()
    let ohneZugriff = aktiv.isEmpty
    sperre.unlock()
    if ohneZugriff { _ = verbinde(pfad: pfad, einhaengen: false) }
    let url = URL(fileURLWithPath: pfad, isDirectory: true)
    var dateien: [String] = []
    var ordner: [String] = []
    var fehler: Error?
    var koordFehler: NSError?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &koordFehler) { u in
      let basis = u.resolvingSymlinksInPath().path
      let fm = FileManager.default
      func merken(_ f: URL) {
        let istOrdner = (try? f.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        var p = f.resolvingSymlinksInPath().path
        if p.hasPrefix(basis) { p = String(p.dropFirst(basis.count)) } else { p = f.lastPathComponent }
        while p.hasPrefix("/") { p.removeFirst() }
        if istOrdner { ordner.append(p) } else { dateien.append(p) }
      }
      if rekursiv {
        guard
          let e = fm.enumerator(
            at: u, includingPropertiesForKeys: [.isDirectoryKey], options: [],
            errorHandler: { _, err in
              fehler = err
              return true
            })
        else { return }
        for case let f as URL in e { merken(f) }
      } else {
        do {
          for f in try fm.contentsOfDirectory(at: u, includingPropertiesForKeys: [.isDirectoryKey]) { merken(f) }
        } catch {
          fehler = error
        }
      }
    }
    if dateien.isEmpty && ordner.isEmpty, let f = koordFehler ?? (fehler as NSError?) {
      return ["fehler": f.localizedDescription]
    }
    return ["dateien": dateien, "ordner": ordner]
  }

  /// „…/smbclientd/7VkjwA…/103/x“ → „…/smbclientd/*/103/x“.
  static func ohneKennung(_ pfad: String) -> String {
    let marke = "/com.apple.filesystems.smbclientd/"
    guard let r = pfad.range(of: marke) else { return pfad.hasSuffix("/") ? String(pfad.dropLast()) : pfad }
    let rest = pfad[r.upperBound...]
    let nachKennung = rest.firstIndex(of: "/").map { String(rest[$0...]) } ?? ""
    let ergebnis = String(pfad[..<r.upperBound]) + "*" + nachKennung
    return ergebnis.hasSuffix("/") ? String(ergebnis.dropLast()) : ergebnis
  }

  static func vergissAlle() -> Bool {
    sperre.lock()
    for (_, url) in aktiv { url.stopAccessingSecurityScopedResource() }
    aktiv.removeAll()
    sperre.unlock()
    UserDefaults.standard.removeObject(forKey: schluessel)
    return true
  }

  /// Beim Wählen des Ordners: Die Freigabe aus der Ordnerauswahl läuft noch,
  /// daher lässt sich jetzt ein Lesezeichen anlegen.
  static func merke(pfad: String) -> Bool {
    guard !pfad.isEmpty else { return false }
    let url = URL(fileURLWithPath: pfad, isDirectory: true)
    let gestartet = url.startAccessingSecurityScopedResource()
    guard let daten = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
    else {
      if gestartet { url.stopAccessingSecurityScopedResource() }
      return false
    }
    var gespeichert =
      UserDefaults.standard.dictionary(forKey: schluessel) as? [String: Data] ?? [:]
    // Ein älteres Lesezeichen desselben Ordners (andere SMB-Kennung) ersetzen.
    for k in gespeichert.keys where ohneKennung(k) == ohneKennung(pfad) { gespeichert.removeValue(forKey: k) }
    gespeichert[pfad] = daten
    UserDefaults.standard.set(gespeichert, forKey: schluessel)
    sperre.lock()
    if gestartet {
      if let alt = aktiv[pfad] { alt.stopAccessingSecurityScopedResource() }
      aktiv[pfad] = url
    }
    sperre.unlock()
    return true
  }
}
