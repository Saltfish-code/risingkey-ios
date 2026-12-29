import Foundation

@main
enum RKEChecks {
    static func main() {
        var count = 0
        func check(_ ok: Bool, line: Int = #line) {
            precondition(ok, "RKE check failed at line \(line)")
            count += 1
        }
        var time = 0.0
        var messages = [String]()
        var sent = [RKEFlow.Command]()
        let flow = RKEFlow(randomTag: 0x72, randomLength: 2, now: { time }) { messages.append($0) }
        let auth = Data([1, 2])
        func start(_ action: IccdCommands.RKEAction? = .lock) {
            flow.start(action, authenticationRandom: auth) { sent.append($0) }
        }
        // 合成测试 tag 和长度，不代表车辆协议。
        func response(_ n: UInt8) -> Data { Data([2, 4, 0x71, 1, 0, 0x72, 2, 1, n]) }
        start(.unlock)
        check(sent.count == 1 && sent[0].msgId == 2 && sent[0].cmdId == 4)
        check(sent[0].encrypted && sent[0].isRequest && flow.waiting)
        start()
        check(sent.count == 1 && messages.last!.contains("在途"))
        check(!flow.receive(Data([2, 5])) && flow.waiting)
        check(flow.receive(response(3)))
        check(sent.count == 2 && sent[1].cmdId == 3 && sent[1].msgId == 2)
        check(sent[1].tlv == Data([1, 3, 0, 1, 3]) && sent[1].encrypted && sent[1].isRequest)
        flow.receive(response(3))
        check(!flow.waiting && sent.count == 2)
        start()
        flow.receive(response(3))
        check(sent.count == 3 && sent.last!.cmdId == 4 && messages.last!.contains("重复"))
        start()
        flow.receive(response(2))
        check(sent.count == 4 && messages.last!.contains("认证"))
        start(nil)
        flow.receive(response(4))
        check(sent.count == 5 && !flow.waiting)
        start()
        flow.receive(response(4))
        check(sent.count == 6 && messages.last!.contains("重复"))
        for invalid in [Data([2, 4]), Data([2, 4, 1, 1, 0]), Data(response(5).dropLast()),
                        response(5) + Data([0]), Data([2, 4, 1, 1, 1, 0x72, 2, 1, 5]),
                        Data([2, 4, 1, 1, 0, 7, 2, 1, 5]), Data([2, 4, 1, 1, 0, 0x72, 1, 5])] {
            let previous = sent.count
            start()
            flow.receive(invalid)
            check(!flow.waiting && sent.count == previous + 1 && messages.last!.contains("格式"))
        }
        start()
        time = 6
        flow.receive(response(5))
        check(sent.count == 14 && !flow.waiting && messages.last!.contains("过期"))
        start()
        check(sent.count == 14 && messages.last!.contains("重新连接"))
        flow.reset()
        start()
        flow.expire()
        flow.receive(response(6))
        check(sent.count == 15 && !flow.waiting && messages.last!.contains("超时"))
        flow.reset()
        start()
        flow.receive(response(7))
        check(sent.count == 17 && sent.last!.tlv == Data([1, 3, 1, 1, 7]))
        start()
        flow.receive(response(3))
        check(sent.count == 18 && messages.last!.contains("重复"))
        enum Failure: Error { case transport }
        flow.start(.search, authenticationRandom: auth) { _ in throw Failure.transport }
        check(!flow.waiting && messages.last!.contains("发送失败"))
        flow.start(.search, authenticationRandom: auth) { command in
            if command.cmdId == 3 {
                start()
                throw Failure.transport
            }
        }
        flow.receive(response(8))
        check(!flow.waiting && sent.count == 18 && messages.last!.contains("作废"))
        start()
        flow.receive(response(8))
        check(sent.count == 19 && messages.last!.contains("重复"))
        let block = Data(repeating: 0, count: 16)
        start()
        check(!flow.handle(flags: IccdFramer.Flags.isRequest, payload: response(9)) { _ in nil })
        check(flow.handle(flags: IccdFramer.Flags.encrypted, payload: block) { _ in nil })
        check(!flow.waiting && sent.count == 20 && messages.last!.contains("解密失败"))
        start()
        check(flow.handle(flags: IccdFramer.Flags.encrypted, payload: block) { _ in response(9) })
        check(sent.count == 22 && sent.last!.tlv == Data([1, 3, 1, 1, 9]))
        start()
        flow.reset()
        flow.receive(response(10))
        check(sent.count == 23 && !flow.waiting)
        // 0.65：ICCE 版本咨询响应（02/08）按官方 createObtainPhoneICCECmd：APDU = 000100 + 01 02 01 00
        let ver = IccdCommands.icceVersionResponse()
        check(ver.msgId == 0x02 && ver.cmdId == 0x08 && !ver.encrypted && !ver.isRequest)
        check(Array(ver.tlv) == [0x00, 0x01, 0x00, 0x01, 0x02, 0x01, 0x00])
        let verFrame = IccdFramer.frames(msgId: ver.msgId, cmdId: ver.cmdId, payload: Data([ver.msgId, ver.cmdId]) + ver.tlv,
                                         encrypted: ver.encrypted, isRequest: ver.isRequest, isAsync: false)[0]
        check(verFrame.count == 16 && verFrame[0] == 0x5A && verFrame[1] == 0 && verFrame[2] == 0x0B && verFrame[3] == 0 && verFrame[4] == 0)
        let verParsed = IccdFramer.parse(verFrame)
        check(verParsed?.payload == Data([0x02, 0x08, 0x00, 0x01, 0x00, 0x01, 0x02, 0x01, 0x00]))
        // 0.68：车端状态/认证结果通知回执（03/02）
        let ack2 = IccdCommands.carStatsAck(kind: 2)
        check(ack2.msgId == 3 && ack2.cmdId == 2 && ack2.tlv == Data([0, 1, 0, 2, 1, 0]) && ack2.encrypted && !ack2.isRequest)
        let ack1 = IccdCommands.carStatsAck(kind: 1)
        check(ack1.tlv == Data([0, 1, 0, 1, 1, 0]) && ack1.encrypted)
        let ack3 = IccdCommands.carStatsAck(kind: 3)
        check(ack3.tlv == Data([0, 1, 0, 3, 1, 0]) && !ack3.encrypted)
        // 0.69：测距响应（02/01）官方字节
        let ranging = IccdCommands.rangingLocationResponse()
        check(ranging.msgId == 0x02 && ranging.cmdId == 0x01 && ranging.tlv == Data([0, 1, 0, 1, 1, 0]) && !ranging.encrypted && !ranging.isRequest)
        let noRange = IccdCommands.rangingNotSupportResponse()
        check(noRange.msgId == 0x02 && noRange.cmdId == 0x01 && noRange.tlv == Data([0, 1, 3]) && !noRange.encrypted)
        print("RKE checks passed: \(count)")
    }
}
