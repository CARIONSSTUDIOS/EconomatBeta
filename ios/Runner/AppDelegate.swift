import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DuoBridge") {
      DuoBridge.register(with: registrar)
    }
  }
}

/// iPhone Duo (iOS 27.1+): sends the fold, the camera and clock areas, and
/// the side of iOS's vertical bars to Flutter, which doesn't read them on iOS
/// yet. Dart side: lib/components/widgets/duo_bridge.dart. Other iPhones and
/// older iOS versions: nothing is sent.
final class DuoBridge: NSObject, FlutterPlugin {
  private let channel: FlutterMethodChannel
  private weak var registrar: FlutterPluginRegistrar?
  private var probe: UIView?

  private init(channel: FlutterMethodChannel, registrar: FlutterPluginRegistrar) {
    self.channel = channel
    self.registrar = registrar
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "economat/duo", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(DuoBridge(channel: channel, registrar: registrar), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "start" else { return result(FlutterMethodNotImplemented) }
    if #available(iOS 27.1, *), probe == nil, let view = registrar?.viewController?.view {
      let probe = DuoProbeView(frame: view.bounds) { [weak self] state in
        self?.channel.invokeMethod("update", arguments: state)
      }
      view.addSubview(probe)
      self.probe = probe
    }
    result(nil)
  }
}

/// Invisible view covering the Flutter view, so its coordinates are Flutter's
/// logical pixels. Sends a new state when the layout, the traits or the hinge
/// change, and only if something is different.
@available(iOS 27.1, *)
private final class DuoProbeView: UIView {
  private let onChange: ([String: Any]) -> Void
  private var last: NSDictionary?

  init(frame: CGRect, onChange: @escaping ([String: Any]) -> Void) {
    self.onChange = onChange
    super.init(frame: frame)
    isUserInteractionEnabled = false
    backgroundColor = .clear
    autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addInteraction(UIHingeInteraction { [weak self] _, _ in
      self?.report()
      // The regions can follow the hinge a little later.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self?.report() }
    })
    registerForTraitChanges(UITraitCollection.systemTraitsAffectingVerticalBarEdge) { (view: DuoProbeView, _) in
      view.report()
    }
  }

  required init?(coder: NSCoder) { fatalError("not used") }

  override func layoutSubviews() {
    super.layoutSubviews()
    report()
  }

  override func safeAreaInsetsDidChange() {
    super.safeAreaInsetsDidChange()
    report()
  }

  /// Active regions of one kind, as [x, y, width, height].
  private func regions(_ kind: UIView.ReservedRegion.Kind) -> [[Double]] {
    reservedRegions(kind: kind).filter(\.isActive).map { region in
      let f = region.frame
      return [f.minX, f.minY, f.width, f.height].map(Double.init)
    }
  }

  private func barSide() -> Any {
    let leftToRight = effectiveUserInterfaceLayoutDirection == .leftToRight
    switch traitCollection.verticalBarEdge {
    case .leading: return leftToRight ? "left" : "right"
    case .trailing: return leftToRight ? "right" : "left"
    default: return NSNull()
    }
  }

  private func report() {
    let state: [String: Any] = [
      "folds": regions(.division),
      "occlusions": regions(.occlusion),
      "bar": barSide(),
    ]
    let snapshot = NSDictionary(dictionary: state)
    if snapshot == last { return }
    last = snapshot
    onChange(state)
  }
}