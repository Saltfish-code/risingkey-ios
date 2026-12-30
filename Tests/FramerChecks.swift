import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// ICCE 帧格式回归：按 reverse/d_b_Parser.java 的线上布局构造合成帧，不连接硬件、不含真实密钥。
var checks = 0
func check(_ ok: Bool, _ message: String) {
    checks += 1
    if !ok {
        print("FRAMER CHECK FAILED: \(message)")
        exit(1)
    }
}

// 1. CRC16-CCITT-FALSE 标准向量
check(IccdFramer.crc16CCITTFalse(Array("123456789".utf8)) == 0x29B1, "CRC vector 0x29B1")

// 2. 官方单帧布局：[5A][lenHi][lenLo][flags][seq][msgId][cmdId][APDU...][crcHi][crcLo]
let singlePayload = Data([0x01, 0x01, 0xAA, 0xBB, 0xCC])
let built = IccdFramer.frames(msgId: 1, cmdId: 1, payload: singlePayload,
                              encrypted: false, isRequest: false, isAsync: false)
check(built.count == 1, "single frame count")
let f = built[0]
let len = Int(f[1]) << 8 | Int(f[2])
check(f.count == 12 && len == 7 && f[3] == 0 && f[4] == 0, "single header bytes")
check(Array(f[5..<10]) == [0x01, 0x01, 0xAA, 0xBB, 0xCC], "single payload position")
let crcCalc = IccdFramer.crc16CCITTFalse(f[0..<10])
check(f[10] == UInt8(crcCalc >> 8) && f[11] == UInt8(crcCalc & 0xFF), "single crc position")
let parsedSingle = IccdFramer.parse(f)
check(parsedSingle?.payload == singlePayload && parsedSingle?.flags == 0 && parsedSingle?.seq == 0, "parse single")
// 0.61 修复：单帧 payload 必须是下标从 0 开始的新 Data，上层才能安全访问 payload[0]/[1]。
check(parsedSingle?.payload.startIndex == 0, "single payload zero-based")
check(parsedSingle?.payload.first == 0x01 && parsedSingle?.payload.dropFirst().first == 0x01, "single payload prefix 01 01")

// 加密单帧：载荷区为密文（flag bit3=1），parse 原样返回密文交给上层解密。
let cipher = Data(repeating: 0xAB, count: 16)
let encFrames = IccdFramer.frames(msgId: 2, cmdId: 4, payload: cipher,
                                  encrypted: true, isRequest: true, isAsync: false)
check(encFrames.count == 1 && encFrames[0][3] == 0x18, "encrypted frame flags")
let parsedEnc = IccdFramer.parse(encFrames[0])
check(parsedEnc?.payload == cipher && parsedEnc?.flags == 0x18, "parse encrypted single")
check(parsedEnc?.payload.startIndex == 0, "encrypted payload zero-based")

// 3. 合成车端 GetProcessDataRequest：三片 × 15 字节（与现场 21:52:01/02/03 的 15 字节通知同尺寸）
//    外层 [01][14] + APDU(20) = 22 字节；加 [msgId,cmdId] 共 24 字节，切成 8+8+8。
let apdu = Data([
    0x80, 0xCA, 0x00, 0x00, 0x14,             // GET DATA, Le=0x14
    0x9F, 0x35, 0x01, 0x00,                   // 9F35 readerType
    0x9F, 0x37, 0x08, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88  // 9F37 vrnd
])
check(apdu.count == 20, "synthetic apdu length")
let wrapped = Data([0x01, 0x14]) + apdu
check(wrapped.count == 22, "synthetic wrapped length")
let region = Data([0x01, 0x01]) + wrapped
check(region.count == 24, "synthetic region length")

func officialFragment(_ slice: Data, flags: UInt8, seq: UInt8) -> Data {
    let l = slice.count + 2
    var out = Data([0x5A, UInt8((l >> 8) & 0xFF), UInt8(l & 0xFF), flags, seq])
    out.append(slice)
    let c = IccdFramer.crc16CCITTFalse(out)
    out.append(UInt8(c >> 8))
    out.append(UInt8(c & 0xFF))
    return out
}
let frag0 = officialFragment(Data(region[0..<8]), flags: 0x11, seq: 0)
let frag1 = officialFragment(Data(region[8..<16]), flags: 0x12, seq: 1)
let frag2 = officialFragment(Data(region[16..<24]), flags: 0x13, seq: 2)
check(frag0.count == 15 && frag1.count == 15 && frag2.count == 15, "fragment sizes match field 15 bytes")
check(IccdFramer.parse(frag0) == nil && IccdFramer.lastParseBuffered, "first fragment buffered")
check(IccdFramer.parse(frag1) == nil && IccdFramer.lastParseBuffered, "middle fragment buffered")
let reassembled = IccdFramer.parse(frag2)
check(reassembled?.payload == region, "third fragment reassembles full region")
check(reassembled?.payload.startIndex == 0, "reassembled payload zero-based")
check(reassembled?.flags == 0x13 && reassembled?.seq == 2, "reassembled flags seq")
check(!IccdFramer.lastParseBuffered, "buffered flag cleared after complete")

// 4. 解外层 TLV 得到 APDU（对应 IccdHandshake.handleCarAPDU 的 d.b.d 解包）
let body = Data(reassembled!.payload.dropFirst(2))   // 去掉 [msgId,cmdId]
let value = IccdFramer.unwrapOuterTLV(body)
check(value == apdu, "unwrap outer TLV -> APDU")
check(value?.prefix(2).map { String(format: "%02x", $0) }.joined() == "80ca", "APDU tag 80CA")
let tlvBody = Data(value!.dropFirst(5))              // substring(10)
check(tlvBody.count == 15, "APDU body after 5-byte header")
check(tlvBody[4] == 0x9F && tlvBody[5] == 0x37 && Int(tlvBody[6]) == 8, "9F37 TLV header")
check(Array(tlvBody[7..<15]) == [0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88], "vrnd bytes")

// 5. 损坏/错位帧不得被误收
var bad = frag2
bad[14] ^= 0xFF
check(IccdFramer.parse(bad) == nil && !IccdFramer.lastParseBuffered, "bad CRC rejected")
var oldLayout = Data([0x5A, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01, 0x01, 0xAA, 0xBB, 0xCC, 0x00, 0x00])
check(IccdFramer.parse(oldLayout) == nil, "old little-endian layout rejected")
IccdFramer.reset()
check(IccdFramer.parse(frag2) == nil, "orphan last fragment rejected after reset")

// 6. 大载荷按 144 字节分片，首/中/末 flags 分别为 bit0、bit1、bit0|bit1，并能完整重组
let big = Data((0..<300).map { UInt8($0 % 251) })
let pieces = IccdFramer.frames(msgId: 1, cmdId: 1, payload: big,
                               encrypted: false, isRequest: false, isAsync: false)
check(pieces.count == 3, "big payload fragments count")
check(pieces[0][3] == 0x01 && pieces[1][3] == 0x02 && pieces[2][3] == 0x03, "fragment flags per parser")
check(IccdFramer.parse(pieces[0]) == nil && IccdFramer.parse(pieces[1]) == nil, "big fragments buffered")
check(IccdFramer.parse(pieces[2])?.payload == big, "big payload reassembled")

// 7. E16：短于 5 字节的原始数据不得当作帧头输出（1 字节不原样打印）
check(IccdFramer.headerHex(Data([0xAB])) == "", "short 1-byte data has no header hex")
check(IccdFramer.headerHex(Data([1, 2, 3, 4])) == "", "short 4-byte data has no header hex")
check(IccdFramer.headerHex(Data([1, 2, 3, 4, 5, 6, 7])) == "0102030405", "5-byte header only for 7-byte frame")

// 8. 0.80：parseTLV 支持非零 startIndex 的 Data 切片与嵌套 TLV（0.79 在 03/04 解析时因此崩溃）
let nestedTLV = Data([0x01, 0x06, 0x03, 0x04, 0xD3, 0x6A, 0x11, 0x23])
let nestedOuter = IccdFramer.parseTLV(nestedTLV)
check(nestedOuter.count == 1 && nestedOuter[0].tag == 1 && nestedOuter[0].value == Data([0x03, 0x04, 0xD3, 0x6A, 0x11, 0x23]), "nested outer TLV parsed")
let nestedInner = IccdFramer.parseTLV(nestedOuter[0].value)
check(nestedInner.count == 1 && nestedInner[0].tag == 3 && nestedInner[0].value == Data([0xD3, 0x6A, 0x11, 0x23]), "nested inner TLV parsed from slice")
let rawSlice = Data([0xAA, 0xBB, 0x01, 0x02, 0x03, 0x04])
let dataSlice: Data = rawSlice[2...]
check(dataSlice.startIndex == 2, "slice startIndex preserved")
let sliceFields = IccdFramer.parseTLV(dataSlice)
check(sliceFields.count == 1 && sliceFields[0].tag == 1 && sliceFields[0].value == Data([0x03, 0x04]) && sliceFields[0].value.startIndex == 0, "parseTLV handles non-zero startIndex and rebases value")

print("Framer checks passed: \(checks)")
