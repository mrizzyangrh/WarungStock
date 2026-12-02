import Flutter
import UIKit
import AudioToolbox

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

    let nativeChannel = FlutterMethodChannel(
      name: "com.warungstock/native",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    nativeChannel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "getBatteryLevel":
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        if level < 0 {
          // Simulator iOS selalu mengembalikan -1.0 karena tidak ada baterai fisik
          result(-1)
        } else {
          result(Int(level * 100))
        }
      case "vibrate":
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}