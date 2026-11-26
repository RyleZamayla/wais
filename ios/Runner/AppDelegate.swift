import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    registerWidgetChannel()
    // Lets the daily reminder show even while the app is open.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// The app hands the home screen widgets their figures here (lib/core/services/home_widgets.dart).
  /// They are stored in the App Group the widgets read from, then the widgets are asked to redraw.
  private func registerWidgetChannel() {
    guard let controller = window?.rootViewController as? FlutterViewController else { return }
    let channel = FlutterMethodChannel(name: "wais/widgets", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "update":
        guard let map = call.arguments as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: map),
              let text = String(data: data, encoding: .utf8)
        else {
          result(FlutterError(code: "bad_args", message: "Expected a map", details: nil))
          return
        }
        UserDefaults(suiteName: "group.com.ryle.cashcompass")?.set(text, forKey: "payload")
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      case "canPin", "pin":
        result(false) // iOS does not let an app add a widget for the user
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
