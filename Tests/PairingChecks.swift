import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// E18：官方 UAES SDK AlgorithmUtil 复现回归（合成向量，不含真实车辆数据）。
var checks = 0
func check(_ ok: Bool, _ name: String) {
    checks += 1
    if !ok {
        print("PAIRING CHECK FAILED: \(name)")
        exit(1)
    }
}
func hex(_ bytes: [UInt8]) -> String {
    bytes.map { String(format: "%02x", $0) }.joined()
}

// 1. SHA-256 标准向量
check(hex(PairingCode.sha256([])) == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "sha256 empty")
check(hex(PairingCode.sha256(Array("abc".utf8))) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "sha256 abc")

// 2. generateDF：reverse(VIN suffix) → sha256 → sha256 → 前 4 字节
check(hex(PairingCode.generateDF(suffix: "ABCDEFGHIJKL")) == "da65205d", "generateDF sample")
check(hex(PairingCode.generateDF(suffix: "4187N2123456")) == "4d705cca", "generateDF VIN suffix")

// 3. xorByteArray：输出长度=第一数组；第二数组按 i % count 循环
check(PairingCode.xorByteArray([0x11, 0x22, 0x33, 0x44], [0xda, 0x65, 0x20, 0x5d]) == [0xcb, 0x47, 0x13, 0x19], "xor 4x4")
check(PairingCode.xorByteArray([1, 2, 3, 4, 5], [1, 2]) == [0, 0, 2, 6, 4], "xor wraps second array")
check(PairingCode.xorByteArray([], [1, 2]).isEmpty, "xor empty")

// 4. generatePairCode：xor → [1..<4] → 6 位 hex → parseInt(16) % 1_000_000 → <100000 加 100000
check(PairingCode.generatePairCode(rnd: [0x11, 0x22, 0x33, 0x44], df: [0xda, 0x65, 0x20, 0x5d]) == 657945, "code 657945")
check(PairingCode.generatePairCode(rnd: [0, 0, 0, 0], df: [0xda, 0x65, 0x20, 0x5d]) == 627421, "code 627421")
check(PairingCode.generatePairCode(rnd: [0, 31, 0, 0], df: [0xda, 0x65, 0x20, 0x5d]) == 103677, "code low branch +100000")
check(PairingCode.generatePairCode(rnd: [1, 2, 3], df: [1, 2, 3, 4]) == nil, "rnd must be 4 bytes")
check(PairingCode.generatePairCode(rnd: [1, 2, 3, 4], df: [1, 2, 3]) == nil, "df must be 4 bytes")
check(PairingCode.displayText(103677) == "103677" && PairingCode.displayText(657945) == "657945", "display text")

// 5. 广播制造商数据提取：5 字节 payload 取前 4；完整 AD 结构兜底；其它长度不猜
check(PairingCode.broadcastRandom(manufacturerData: Data([0x11, 0x22, 0x33, 0x44, 0x55])) == [0x11, 0x22, 0x33, 0x44], "mfg 5 bytes")
check(PairingCode.broadcastRandom(manufacturerData: Data([6, 0xFF, 0x11, 0x22, 0x33, 0x44, 0x55])) == [0x11, 0x22, 0x33, 0x44], "full AD fallback")
check(PairingCode.broadcastRandom(manufacturerData: Data([0x11, 0x22, 0x33, 0x44])) == nil, "mfg 4 bytes nil")
check(PairingCode.broadcastRandom(manufacturerData: Data([1, 2, 3, 4, 5, 6])) == nil, "mfg 6 bytes nil")
check(PairingCode.broadcastRandom(manufacturerData: nil) == nil, "mfg nil")

// 6. VIN + manufacturerData 组合
check(PairingCode.pairingCode(vin: "LSVAM4187N2123456", manufacturerData: Data([0x11, 0x22, 0x33, 0x44, 0x55])) == 402510, "pairingCode 402510")
check(PairingCode.pairingCode(vin: "LSVAM4187N2123456", manufacturerData: Data([0, 0, 0, 0, 0])) == 363786, "pairingCode 363786")
check(PairingCode.pairingCode(vin: "4187N2123456", manufacturerData: Data([0x11, 0x22, 0x33, 0x44, 0x55])) == 402510, "12-char suffix accepted")
check(PairingCode.pairingCode(vin: "SHORT", manufacturerData: Data([0x11, 0x22, 0x33, 0x44, 0x55])) == nil, "vin length invalid")
check(PairingCode.pairingCode(vin: "LSVAM4187N2123456", manufacturerData: nil) == nil, "no mfg no code")

// 7. E18 修订：现场口径/补记项/隐私说明共用常量，禁止自动朗读或明文常驻
check(PairingNotice.policy.contains("核对数字一致或系统直接确认时，可按系统提示确认一次"), "policy confirm once")
check(PairingNotice.policy.contains("只手动输入系统或车机明确显示的本次码一次"), "policy manual enter once")
check(PairingNotice.policy.contains("出现替换/解绑/覆盖提示立即取消并停止；失败或码失效不重试"), "policy stop on replace")
check(PairingNotice.record.contains("「已手动确认」「已输入一次」「取消未输入」"), "record actual actions")
check(PairingNotice.codePrivacy.contains("默认用圆点遮挡"), "privacy masked default")
check(PairingNotice.codePrivacy.contains("显示 15 秒并自动隐藏"), "privacy 15s auto hide")
check(PairingNotice.codePrivacy.contains("进入后台、离开页面或换轮立即遮挡"), "privacy background cover")
check(PairingNotice.codePrivacy.contains("不自动朗读数字"), "privacy no auto speech")

print("Pairing checks passed: \(checks)")
