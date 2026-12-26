import Foundation

enum ScanPolicy {
    static func suffix(_ input: String) -> String? {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard value.isEmpty || (value.count == 12 && value.utf8.allSatisfy({ (33...126).contains($0) })) else { return nil }
        return value.uppercased()
    }

    static func matches(_ name: String, target: String?) -> Bool {
        guard let target, !target.isEmpty else { return false }
        return name.uppercased().hasSuffix(target)
    }

    static func signal(_ rssi: Int) -> String {
        (-127...20).contains(rssi) ? "\(rssi) dBm" : "信号未知"
    }

    static func fresh(_ age: TimeInterval) -> Bool {
        age >= 0 && age < 15
    }
}
