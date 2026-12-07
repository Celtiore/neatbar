import AppKit

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate
// La politique d'activation (Dock ou non) est appliquée par AppDelegate selon les réglages de l'app.
application.run()
