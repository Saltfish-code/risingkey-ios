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
