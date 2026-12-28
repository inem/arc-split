// split-urls: print the address of every page shown in Arc's front window, left to right.
// A split shows several pages at once; each is a web area with its own address.
// Exit: 0 printed, 2 Arc not running, 3 no accessibility, 4 no page found.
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

guard AXIsProcessTrusted() else { die(3, "no Accessibility permission for the app that runs this command") }
guard let arc = NSRunningApplication.runningApplications(withBundleIdentifier: "company.thebrowser.Browser").first
else { die(2, "Arc is not running") }
let ax = AXUIElementCreateApplication(arc.processIdentifier)
AXUIElementSetMessagingTimeout(ax, 1.0)

guard let win = (attr(ax, "AXFocusedWindow") ?? attr(ax, "AXMainWindow")) else { die(4, "Arc has no window in front") }

// Pages sit at window > split group > scroll area > web area. Only those containers are entered:
// the sidebar with its hundreds of tabs and the content of the pages are never walked.
var found: [(x: CGFloat, url: String)] = []
func walk(_ e: AXUIElement, _ depth: Int) {
    let role = attr(e, "AXRole") as? String ?? ""
    if role == "AXWebArea" {
        var url = ""
        if let u = attr(e, "AXURL") { url = (u as? URL)?.absoluteString ?? (u as? String) ?? "" }
        var p = CGPoint.zero
        if let pos = attr(e, "AXPosition") { AXValueGetValue(pos as! AXValue, .cgPoint, &p) }
        if !url.isEmpty { found.append((p.x, url)) }
        return
    }
    if depth > 0 && !["AXSplitGroup", "AXScrollArea"].contains(role) { return }
    if depth > 6 { return }
    for c in children(e) { walk(c, depth + 1) }
}
walk(win as! AXUIElement, 0)

guard !found.isEmpty else { die(4, "no page found in Arc's front window") }
for f in found.sorted(by: { $0.x < $1.x }) { print(f.url) }
