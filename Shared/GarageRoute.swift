import Foundation

enum GarageRoute: String, CaseIterable {
    case status, lock, unlock, climate, locate

    var url: URL { URL(string: "risingkey://garage/" + rawValue)! }

    var title: String {
        switch self {
        case .status: return "车况"
        case .lock: return "锁车"
        case .unlock: return "解锁"
        case .climate: return "空调"
        case .locate: return "寻车"
        }
    }

    var symbol: String {
        switch self {
        case .status: return "car.side"
        case .lock: return "lock.fill"
        case .unlock: return "lock.open.fill"
        case .climate: return "fan.fill"
        case .locate: return "location.fill"
        }
    }
}
