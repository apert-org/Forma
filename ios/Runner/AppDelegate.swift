import Flutter
import UIKit
import UserNotifications
import AudioToolbox
import Darwin

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if notification.request.identifier == "forma_rest" {
      completionHandler([.banner, .sound])
    } else {
      super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FormaTime") else { return }
    let workout = FlutterMethodChannel(name: "app.apert.forma/workout", binaryMessenger: registrar.messenger())
    workout.setMethodCallHandler { call, result in
      let center = UNUserNotificationCenter.current()
      switch call.method {
      case "sample":
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        let elapsed = info.denom > 0
          ? Double(mach_continuous_time()) * Double(info.numer) / Double(info.denom) / 1_000_000
          : 0
        var bootId = ""
        var uuidSize = 0
        if sysctlbyname("kern.bootsessionuuid", nil, &uuidSize, nil, 0) == 0, uuidSize > 1 {
          var buffer = [CChar](repeating: 0, count: uuidSize)
          if sysctlbyname("kern.bootsessionuuid", &buffer, &uuidSize, nil, 0) == 0 {
            bootId = String(cString: buffer)
          }
        }
        if bootId.isEmpty {
          var boot = timeval()
          var size = MemoryLayout<timeval>.size
          if sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0 {
            bootId = "\(boot.tv_sec)"
          }
        }
        result(["utc_ms": Int64(Date().timeIntervalSince1970 * 1000),
                "elapsed_ms": Int64(elapsed),
                "boot_id": bootId])
      case "cancel":
        center.removePendingNotificationRequests(withIdentifiers: ["forma_rest"])
        center.removeDeliveredNotifications(withIdentifiers: ["forma_rest"])
        result(nil)
      case "requestNotifications":
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
          DispatchQueue.main.async { result(granted) }
        }
      case "schedule":
        center.removePendingNotificationRequests(withIdentifiers: ["forma_rest"])
        guard let args = call.arguments as? [String: Any],
              let remaining = args["remaining_ms"] as? NSNumber else {
          result(FlutterError(code: "workout_device", message: "Invalid timer", details: nil)); return
        }
        let ms = remaining.doubleValue
        guard ms.isFinite, ms >= 0, ms <= 86_400_000 else {
          result(FlutterError(code: "workout_device", message: "Invalid timer", details: nil)); return
        }
        guard args["notifications"] as? Bool == true, ms > 0 else { result(nil); return }
        let content = UNMutableNotificationContent()
        content.title = "Rest complete"
        content.body = "Ready for your next set"
        if args["sound"] as? Bool == true { content.sound = .default }
        let request = UNNotificationRequest(identifier: "forma_rest", content: content,
          trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, ms / 1000), repeats: false))
        center.add(request) { error in
          DispatchQueue.main.async {
            result(error == nil ? nil : FlutterError(code: "workout_device", message: "Signal unavailable", details: nil))
          }
        }
      case "foregroundSignal":
        if let args = call.arguments as? [String: Bool] {
          if args["sound"] == true { AudioServicesPlaySystemSound(1007) }
          if args["vibration"] == true { AudioServicesPlaySystemSound(kSystemSoundID_Vibrate) }
        }
        result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
    let channel = FlutterMethodChannel(name: "app.apert.forma/time", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      if call.method == "zoneId" { result(TimeZone.current.identifier) }
      else { result(FlutterMethodNotImplemented) }
    }
    let theme = FlutterMethodChannel(name: "app.apert.forma/theme", binaryMessenger: registrar.messenger())
    theme.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setTheme",
            let args = call.arguments as? [String: Any],
            let mode = args["mode"] as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      let style: UIUserInterfaceStyle
      switch mode {
      case "light": style = .light
      case "dark": style = .dark
      default: style = .unspecified
      }
      DispatchQueue.main.async {
        let sceneWindows = UIApplication.shared.connectedScenes
          .compactMap { $0 as? UIWindowScene }
          .flatMap { $0.windows }
        if sceneWindows.isEmpty {
          self?.window?.overrideUserInterfaceStyle = style
        } else {
          for window in sceneWindows {
            window.overrideUserInterfaceStyle = style
          }
        }
        result(nil)
      }
    }
  }
}
