import AppKit; import WebKit
let a = CommandLine.arguments
let file = URL(fileURLWithPath: a[1]); let out = a[2]
let w = CGFloat(Double(a[3])!), h = CGFloat(Double(a[4])!)
let app = NSApplication.shared
class D: NSObject, WKNavigationDelegate {
  func webView(_ wv: WKWebView, didFinish n: WKNavigation!) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
      let c = WKSnapshotConfiguration(); c.rect = CGRect(x: 0, y: 0, width: w, height: h); c.snapshotWidth = NSNumber(value: Double(w*3))
      wv.takeSnapshot(with: c) { img, err in
        guard let img = img, let t = img.tiffRepresentation, let r = NSBitmapImageRep(data: t), let p = r.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) else { print("err", err as Any); exit(1) }
        try! p.write(to: URL(fileURLWithPath: out)); print("saved", r.pixelsWide, r.pixelsHigh); exit(0)
      }
    }
  }
}
let win = NSWindow(contentRect: CGRect(x: 0, y: 0, width: w, height: h), styleMask: [.borderless], backing: .buffered, defer: false)
let wv = WKWebView(frame: CGRect(x: 0, y: 0, width: w, height: h)); let d = D(); wv.navigationDelegate = d
win.contentView = wv
wv.loadFileURL(file, allowingReadAccessTo: file.deletingLastPathComponent())
DispatchQueue.main.asyncAfter(deadline: .now() + 30) { print("timeout"); exit(2) }
app.run()
