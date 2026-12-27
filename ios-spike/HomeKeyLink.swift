import Combine
import Foundation

// A saved observation target identifies a peripheral only. Never start authentication or RKE here.
final class HomeKeyLink: ObservableObject {
    @Published private(set) var state = IccdBleClient.Link.disconnected
    @Published private(set) var detail = ""
    private var client: IccdBleClient?
    private var attempt = UUID()

    var action: String {
        switch state {
        case .disconnected: return detail.isEmpty ? "连接" : "重新连接"
        case .connected: return "断开"
        default: return "取消"
        }
    }

    func toggle(target: String, busy: Bool) {
        guard state == .disconnected else { return stop() }
        guard !busy else {
            detail = "请先停止蓝牙实测或诊断"
            return
        }
        guard let id = UUID(uuidString: target) else {
            detail = "请在「我的 → 高级与调试 → 蓝牙实测与标定 → 蓝牙工具与诊断」核对车辆并记住当前目标"
            return
        }
        state = .starting
        detail = ""
        let token = attempt
        client = IccdBleClient(onLog: { _ in }, target: id) { [weak self] state, message in
            guard let self, token == self.attempt else { return }
            if state == .disconnected { self.stop() }
            self.state = state
            self.detail = message
        }
    }

    func stop() {
        attempt = UUID()
        client?.disconnect()
        client = nil
        state = .disconnected
        detail = ""
    }
}
