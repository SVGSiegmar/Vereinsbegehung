import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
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

    super.awakeFromNib()
  }
}
