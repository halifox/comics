import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let visibleSize = screen?.visibleFrame.size ?? NSSize(width: 1100, height: 740)
    contentViewController = flutterViewController
    contentMinSize = NSSize(width: 360, height: 440)
    setContentSize(NSSize(
      width: min(1100, visibleSize.width),
      height: min(740, visibleSize.height - 28)
    ))
    center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
