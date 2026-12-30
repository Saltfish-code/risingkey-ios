import Foundation

/// 按 com.uaes.key.core.CommandCenter / Constants 复刻的 ICCE 命令构造器。
enum IccdCommands {

    enum RKEAction {
        case unlock, lock, trunkUnlock, trunkLock, search
    }

    /// RKE Step 1：向车请求挑战随机数（官方 createRkeRndCmd：加密 + isRequest，非异步）
    static func rkeChallenge(challengeType: UInt8 = 1) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool) {
        let tlv = IccdFramer.tlv(tag: 0x01, hex: String(format: "%02x", challengeType))
        return (0x02, 0x04, tlv, true, true, false)
    }

    /// RKE Step 2：带挑战随机数执行解锁/上锁/寻车（官方 createRemoteVehicleControlCmd：加密 + isRequest + 异步）
    static func rke(action: RKEAction, rnd: Data) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool) {
        let hexRnd = rnd.hexString
        let tag: UInt8
        let value: String
        switch action {
        case .unlock:      tag = 0x01; value = "00" + hexRnd
        case .lock:        tag = 0x01; value = "01" + hexRnd
        case .trunkUnlock: tag = 0x02; value = "00" + hexRnd
        case .trunkLock:   tag = 0x02; value = "01" + hexRnd
        case .search:      tag = 0x03; value = hexRnd
        }
        let tlv = IccdFramer.tlv(tag: tag, hex: value)
        return (0x02, 0x03, tlv, true, true, true)
    }

    /// 车辆信息查询：0=上次命令状态，1=门锁状态，2=发动机状态，3=车窗状态
    static func carInfo(kind: UInt8) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let tlv = IccdFramer.tlv(tag: 0x01 + kind, hex: "00")
        return (0x02, 0x05, tlv, true, true)
    }

    /// 0.83：移动终端状态通知（01~07），按官方 createAppStatsNotifyCmd：03/01、加密 + isRequest + 异步。
    /// 原厂 SDK 自动使用 04=APP_STOP_MOVE、05=APP_MOVE（每 5 秒最多一次）；07=APP_ONLINE 等为固定码。
    static func appStatusNotify(_ status: UInt8) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool) {
        let tlv = IccdFramer.tlv(tag: 0x01, hex: String(format: "%02x", status))
        return (0x03, 0x01, tlv, true, true, true)
    }

    /// 0.86：官方个性化/灵敏度设置（createPersonalizedRequestCmd）：80/10，加密 + isRequest，非异步。
    /// 0.87：入参只接受 8 位二进制字符串（如 00100111）；调用前用 AuxiliaryInfo.personalizedDataText 把十六进制字节（如 27）转成 8 位二进制。
    /// 官方按二进制转 1 字节后发 TLV 01 01 <byte>。
    static func personalizedRequest(_ bits: String) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)? {
        let text = bits.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count == 8, text.allSatisfy({ $0 == "0" || $0 == "1" }),
              let value = UInt8(text, radix: 2) else { return nil }
        let tlv = IccdFramer.tlv(tag: 0x01, hex: String(format: "%02x", value))
        return (0x80, 0x10, tlv, true, true, false)
    }

    /// 车主钥匙 K1 下发 Step 2：获取车辆激活状态
    static func obtainActiveStatus() -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let tlv = IccdFramer.tlv(tag: 0x02, hex: "F3")
        return (0x80, 0x01, tlv, true, false)
    }

    /// 车主钥匙 K1 下发 Step 3：写入 s1 参数
    static func ownerK1(s1: String) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let tlv = IccdFramer.tlv(tag: 0x03, hex: s1)
        return (0x80, 0x01, tlv, true, false)
    }

    /// 认证响应（tag 77 + 数据 + 000100 + 9000）
    static func authResponse(data: Data) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let inner = IccdFramer.tlv(tag: 0x77, value: data) + Data(hexStr: "000100")! + Data(hexStr: "9000")!
        let tlv = Data([0x01, UInt8(inner.count)]) + inner
        return (0x01, 0x01, tlv, false, false)
    }

    /// 0.65：ICCE 版本咨询响应（官方 CommandCenter.createObtainPhoneICCECmd(Constants.SDK_ICCE_VERSION)）
    /// 收到车端 msgId=02 cmdId=08 后回发：APDU = 000100 + TLV(01, len=2, 0100)，未加密单帧。
    static func icceVersionResponse() -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let apdu = Data([0x00, 0x01, 0x00]) + IccdFramer.tlv(tag: 0x01, hex: "0100")
        return (0x02, 0x08, apdu, false, false)
    }

    /// 0.68：车端状态/认证结果通知回执（官方 CommandCenter.createCarStatsNotifyRespCmd）
    /// msgId=03 cmdId=02，APDU=`000100 + [kind, 01, 00]`；kind 1=状态变化/2=APDU执行结果(认证)/3=心跳。
    /// 官方 isEncrypt：kind 1/2 为 true，心跳(3)为 false；isRequest=false、async=false。
    static func carStatsAck(kind: UInt8) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let tlv = Data([0x00, 0x01, 0x00, kind, 0x01, 0x00])
        return (0x03, 0x02, tlv, kind != 0x03, false)
    }

    /// 0.69：测距位置响应（官方 CommandCenter.createRangingLocation）：msgId=02 cmdId=01，APDU=000100010100，未加密
    static func rangingLocationResponse() -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        return (0x02, 0x01, Data([0x00, 0x01, 0x00, 0x01, 0x01, 0x00]), false, false)
    }

    /// 0.69：不支持的测距类型响应（官方 createNotSupportCmd）：msgId=02 cmdId=01，APDU=000103，未加密
    static func rangingNotSupportResponse() -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        return (0x02, 0x01, Data([0x00, 0x01, 0x03]), false, false)
    }

    /// 0.72：移动终端信息响应（官方 createMobileTerminalResponseCmd）：msg 02/06，加密、非 isRequest、非异步。
    /// payload = 000100 + TLV(01, len, body)；body 由 AuxiliaryInfo 按官方字段拼接（含 1 字节 calibrationData 长度前缀）。
    static func mobileTerminalResponse(_ info: AuxiliaryInfo) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)? {
        guard let body = info.mobileTerminalBody, body.count <= 255 else { return nil }
        let tlv = Data([0x00, 0x01, 0x00, 0x01, UInt8(body.count)]) + body
        return (0x02, 0x06, tlv, true, false, false)
    }

    /// 0.72：额外标定响应（官方 createExtraCalibrationResponseCmd）：msg 02/06，加密、payload=000100 + TLV(04, len, signatureSupp ‖ calibrationDataSupp)。
    static func extraCalibrationResponse(_ info: AuxiliaryInfo) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)? {
        guard let body = info.extraCalibrationBody, body.count <= 255 else { return nil }
        let tlv = Data([0x00, 0x01, 0x00, 0x04, UInt8(body.count)]) + body
        return (0x02, 0x06, tlv, true, false, false)
    }

    /// 0.76：车端 RTC/白名单请求（03/04）的同步 ACK（官方 createForwardResSync）。
    /// payload = 000100 + TLV(01, 03, type 01 00)；type=1 未加密，其余加密；非 isRequest、非异步。
    static func rtcResSync(type: UInt8) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool) {
        let tlv = Data([0x00, 0x01, 0x00, 0x01, 0x03, type, 0x01, 0x00])
        return (0x03, 0x04, tlv, type != 0x01, false, false)
    }

    /// 0.76：车端 RTC/白名单异步响应（03/05，官方 createForwardResASync）：
    /// payload = TLV(01, TLV(type, signature))；type=1 未加密，其余加密；官方 isRequest=true、非异步。
    static func rtcResAsync(type: UInt8, signatureHex: String) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)? {
        guard let sig = Data(hexStr: signatureHex), !sig.isEmpty, sig.count <= 255 else { return nil }
        let inner = Data([type, UInt8(sig.count)]) + sig
        guard inner.count <= 255 else { return nil }
        let tlv = Data([0x01, UInt8(inner.count)]) + inner
        return (0x03, 0x05, tlv, type != 0x01, true, false)
    }

    /// RKE 动作的固定英文 token（仅用于摘要事件详情，不含任何内容/随机数）
    static func rkeToken(_ action: RKEAction) -> String {
        switch action {
        case .unlock: return "unlock"
        case .lock: return "lock"
        case .trunkUnlock: return "trunkUnlock"
        case .trunkLock: return "trunkLock"
        case .search: return "search"
        }
    }

    /// RKE 动作的中文名（仅用于界面/日志固定文案）
    static func rkeLabel(_ action: RKEAction) -> String {
        switch action {
        case .unlock: return "解锁"
        case .lock: return "上锁"
        case .trunkUnlock: return "后备箱解锁"
        case .trunkLock: return "后备箱上锁"
        case .search: return "寻车"
        }
    }

    /// 离线次数查询
    static func offlineCountQuery() -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool) {
        let tlv = IccdFramer.tlv(tag: 0x01, hex: "00")
        return (0x02, 0x0A, tlv, true, true)
    }
}
