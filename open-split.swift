// open-split URL: press Arc's "Add Split View" and enter URL in the new pane.
// Keys are posted to Arc's pid only, so they can never land in another app.
// Exit: 0 opened, 2 Arc not running, 3 no accessibility, 4 pane prompt not found, 5 text mismatch.
import AppKit
import ApplicationServices

func die(_ code: Int32, _ msg: String) -> Never {
    FileHandle.standardError.write((msg + "\n").data(using: .utf8)!)
    exit(code)
}
func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func children(_ e: AXUIElement) -> [AXUIElement] { attr(e, "AXChildren") as? [AXUIElement] ?? [] }
func title(_ e: AXUIElement) -> String { attr(e, "AXTitle") as? String ?? "" }

let args = CommandLine.arguments
guard args.count >= 2 else { die(64, "usage: open-split URL") }
let url = args[1]
let debug = args.contains("--debug")
func log(_ s: String) { if debug { print(s) } }

guard AXIsProcessTrusted() else { die(3, "no Accessibility permission for the app that runs this command") }
guard let arc = NSRunningApplication.runningApplications(withBundleIdentifier: "company.thebrowser.Browser").first
else { die(2, "Arc is not running") }
let pid = arc.processIdentifier
let ax = AXUIElementCreateApplication(pid)
AXUIElementSetMessagingTimeout(ax, 1.0)

func frontPid() -> pid_t? {
    RunLoop.current.run(until: Date().addingTimeInterval(0.02))
    return NSWorkspace.shared.frontmostApplication?.processIdentifier
}
if frontPid() != pid {
    arc.activate(options: [])
    for _ in 0..<50 where frontPid() != pid { usleep(20_000) }
}

func item(_ menu: String, _ name: String) -> AXUIElement? {
    guard let bar = attr(ax, "AXMenuBar") else { return nil }
    for m in children(bar as! AXUIElement) where title(m) == menu {
        for list in children(m) { for i in children(list) where title(i) == name { return i } }
    }
    return nil
}
func focused() -> AXUIElement? { attr(ax, "AXFocusedUIElement").map { $0 as! AXUIElement } }
func isText(_ e: AXUIElement) -> Bool {
    ["AXTextField", "AXTextArea", "AXComboBox"].contains(attr(e, "AXRole") as? String ?? "")
}
func value(_ e: AXUIElement) -> String { attr(e, "AXValue") as? String ?? "" }

guard let add = item("View", "Add Split View") else { die(4, "menu item View > Add Split View not found") }
let before = focused()
let pressed = AXUIElementPerformAction(add, "AXPress" as CFString)
log("press \(pressed.rawValue)")

// The prompt of the new pane is an empty text field that was not focused before.
var field: AXUIElement?
let deadline = Date().addingTimeInterval(3)
while Date() < deadline {
    if let f = focused(), isText(f), value(f).isEmpty, before.map({ !CFEqual($0, f) }) ?? true { field = f; break }
    usleep(50_000)
}
if debug, let f = focused() {
    log("focus \(attr(f, "AXRole") as? String ?? "?") id=\(attr(f, "AXIdentifier") as? String ?? "") ph=\(attr(f, "AXPlaceholderValue") as? String ?? "") len=\(value(f).count)")
}
guard let prompt = field else { die(4, "the new pane did not show its address prompt; nothing was typed") }

let src = CGEventSource(stateID: .privateState)
func key(_ code: CGKeyCode, text: String? = nil) {
    for down in [true, false] {
        let e = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: down)!
        e.flags = []
        if let t = text { let u = Array(t.utf16); e.keyboardSetUnicodeString(stringLength: u.count, unicodeString: u) }
        e.postToPid(pid)
    }
    usleep(8_000)
}
// A CGEvent carries at most 20 UTF-16 units; the layout does not matter.
var rest = Substring(url)
while !rest.isEmpty { key(0, text: String(rest.prefix(16))); rest = rest.dropFirst(16) }

func settle(_ ok: () -> Bool) -> Bool {
    for _ in 0..<30 { if ok() { return true }; usleep(50_000) }
    return false
}
_ = settle { value(prompt).hasPrefix(url) }
if value(prompt) != url { key(117) }  // forward delete drops an inline completion
guard settle({ value(prompt) == url }) else {
    log("value \(value(prompt))")
    die(5, "the prompt does not hold the address as typed; Return was not pressed")
}
key(36)
log("entered")
