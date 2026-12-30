import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.gelsin.app/device_install",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "getDeviceAndInstallInfo" {
        var systemInfo = utsname()
        uname(&systemInfo)
        let identifier = withUnsafePointer(to: &systemInfo.machine) {
          $0.withMemoryRebound(to: CChar.self, capacity: 1) { ptr in
            String(cString: ptr)
          }
        }
        let shortVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        let isSandbox = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        result([
          "platform": "iOS",
          "brand": "Apple",
          "model": identifier.isEmpty ? UIDevice.current.model : identifier,
          "deviceName": "Apple \(identifier.isEmpty ? UIDevice.current.model : identifier)",
          "osVersion": "iOS \(UIDevice.current.systemVersion)",
          "appVersion": "\(shortVersion)+\(buildNumber)",
          "installerPackageName": isSandbox ? "TestFlight / Dev" : "App Store"
        ])
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
