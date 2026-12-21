import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  // NOT COMPILED: written on Windows without Xcode; build and test on a Mac before release.
  private var secureChannel: FlutterMethodChannel?
  private var secureMode = false
  private var inBackground = false
  private var cover: UIView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerSecurityChannel(engineBridge.applicationRegistrar.messenger())
  }

  // iOS has no public API that blocks screenshots. Protected pages are covered
  // while the screen is recorded or mirrored, and in the app switcher.
  private func registerSecurityChannel(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "id.nawa.vbat.vbat_ponsel/security", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "enableSecureMode":
        self.secureMode = true
        self.updateCover()
        channel.invokeMethod("onScreenRecordingChanged", arguments: UIScreen.main.isCaptured)
        result(true)
      case "disableSecureMode":
        self.secureMode = false
        self.updateCover()
        result(true)
      case "isSecureModeSupported":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    secureChannel = channel

    let center = NotificationCenter.default
    center.addObserver(
      forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.secureChannel?.invokeMethod(
        "onScreenRecordingChanged", arguments: UIScreen.main.isCaptured)
      self?.updateCover()
    }
    center.addObserver(
      forName: UIApplication.willResignActiveNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.inBackground = true
      self?.updateCover()
    }
    center.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.inBackground = false
      self?.updateCover()
    }
  }

  private func updateCover() {
    let hide = secureMode && (inBackground || UIScreen.main.isCaptured)
    if !hide {
      cover?.removeFromSuperview()
      cover = nil
      return
    }
    guard cover == nil, let window = keyWindow() else { return }
    let view = UIView(frame: window.bounds)
    view.backgroundColor = .black
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    let label = UILabel(frame: view.bounds.insetBy(dx: 32, dy: 0))
    label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    label.text = "Materi eksklusif disembunyikan selama layar direkam atau dibagikan. Hentikan perekaman untuk melanjutkan."
    label.textColor = .white
    label.textAlignment = .center
    label.numberOfLines = 0
    view.addSubview(label)
    window.addSubview(view)
    cover = view
  }

  private func keyWindow() -> UIWindow? {
    return UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
  }
}
