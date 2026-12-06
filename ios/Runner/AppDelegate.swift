import Flutter
import UIKit
import WebKit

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
    let channel = FlutterMethodChannel(
      name: "com.sirajmuslim.app/cookies",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "getCookieHeader" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let arguments = call.arguments as? [String: Any],
        let urlString = arguments["url"] as? String,
        let url = URL(string: urlString),
        let host = url.host
      else {
        result(nil)
        return
      }
      WKWebsiteDataStore.default().httpCookieStore.getAllCookies { cookies in
        let header = cookies
          .filter { cookie in Self.cookie(cookie, matches: host) }
          .map { "\($0.name)=\($0.value)" }
          .joined(separator: "; ")
        DispatchQueue.main.async {
          result(header.isEmpty ? nil : header)
        }
      }
    }
  }

  private static func cookie(_ cookie: HTTPCookie, matches host: String) -> Bool {
    let domain = cookie.domain.lowercased()
    let target = host.lowercased()
    if domain == target { return true }
    let bare = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
    return target == bare || target.hasSuffix(".\(bare)")
  }
}
