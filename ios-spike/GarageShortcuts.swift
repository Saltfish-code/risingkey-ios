import UIKit
import Combine

@MainActor
final class GarageShortcuts: ObservableObject {
    static let shared = GarageShortcuts()
    @Published var pending: GarageRoute?

    @discardableResult
    func open(_ address: String) -> Bool {
        guard let route = GarageRoute.allCases.first(where: { $0.url.absoluteString == address }) else {
            return false
        }
        pending = route
        return true
    }
}

final class GarageAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // 0.86：后台蓝牙唤醒/冷启动时不依赖 SwiftUI 前台视图，先恢复无感运行状态。
        // 0.97（E42）：记录系统提供的启动来源线索（蓝牙/定位/URL/后台启动/用户打开），便于区分系统拉起与手动打开。
        let keys = launchOptions.map { Set($0.keys) } ?? Set<UIApplication.LaunchOptionsKey>()
        let reason: String
        if keys.contains(.bluetoothCentrals) || keys.contains(.bluetoothPeripherals) {
            reason = "bluetooth"
        } else if keys.contains(.location) {
            reason = "location"
        } else if keys.contains(.url) || keys.contains(.shortcutItem) {
            reason = "userLink"
        } else {
            reason = application.applicationState == .background ? "backgroundLaunch" : "userOpen"
        }
        Task { @MainActor in PresenceModel.shared.bootPassiveRuntime(launchReason: reason) }
        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if let item = options.shortcutItem {
            GarageShortcuts.shared.open(item.type)
        }
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = GarageSceneDelegate.self
        return configuration
    }
}

final class GarageSceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene, performActionFor item: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        completionHandler(GarageShortcuts.shared.open(item.type))
    }
}
