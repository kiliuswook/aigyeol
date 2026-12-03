import AppTrackingTransparency
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // 오늘의 미션·약속 알림(flutter_local_notifications)이 앱을 켜 둔 동안에도 보이게
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // 가족 초대 이어 가기(deeplink.dart): 초대 페이지(go/)가 앱스토어로 보내기 전에 복사해 둔 초대 링크를 설치 뒤 처음 켤 때 한 번 읽는다.
    // 복사된 것이 웹 주소일 때만 읽는다(주소가 아니면 붙여넣기 허용 창을 띄우지 않음).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WWInviteClip") {
      let clip = FlutterMethodChannel(name: "childmbti/clip", binaryMessenger: registrar.messenger())
      clip.setMethodCallHandler { call, result in
        guard call.method == "inviteUrl" else {
          result(FlutterMethodNotImplemented)
          return
        }
        let pb = UIPasteboard.general
        guard pb.hasStrings else {
          result(nil)
          return
        }
        if #available(iOS 15, *) {
          pb.detectPatterns(for: [UIPasteboard.DetectionPattern.probableWebURL]) { r in
            DispatchQueue.main.async {
              if case .success(let found) = r, found.contains(UIPasteboard.DetectionPattern.probableWebURL) {
                result(pb.string)
              } else {
                result(nil)
              }
            }
          }
        } else {
          result(pb.string)
        }
      }
    }
    // 앱 추적 허용(ATT) 창. 광고 SDK 를 켜기 전에 lib/ads.dart 가 부른다(애플 5.1.2).
    // 결과: 0 아직 안 정함, 1 제한됨, 2 거부, 3 허용
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WWTracking") {
      let channel = FlutterMethodChannel(name: "childmbti/att", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        guard call.method == "request" else {
          result(FlutterMethodNotImplemented)
          return
        }
        if #available(iOS 14, *) {
          let now = ATTrackingManager.trackingAuthorizationStatus
          if now != .notDetermined {
            result(Int(now.rawValue))
            return
          }
          DispatchQueue.main.async {
            ATTrackingManager.requestTrackingAuthorization { status in
              DispatchQueue.main.async { result(Int(status.rawValue)) }
            }
          }
        } else {
          result(3)
        }
      }
    }
  }
}
