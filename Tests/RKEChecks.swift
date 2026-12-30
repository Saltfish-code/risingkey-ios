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
        var events = [String]()
        let flow = RKEFlow(randomTag: 0x72, randomLength: 2, now: { time }, onEvent: { event in
            switch event {
            case .started(let action): events.append("started:\(action.map { IccdCommands.rkeToken($0) } ?? "none")")
            case .challengeOk(let action): events.append("challengeOk:\(action.map { IccdCommands.rkeToken($0) } ?? "none")")
            case .actionSent(let action): events.append("actionSent:\(IccdCommands.rkeToken(action))")
            case .result(let ok, _): events.append(ok ? "result:ok" : "result:fail")
            case .timedOut(let stage): events.append("timeout:\(stage)")
            case .failed(let stage): events.append("failed:\(stage)")
            }
        }) { messages.append($0) }
        let auth = Data([1, 2])
        @discardableResult
        func start(_ action: IccdCommands.RKEAction? = .lock) -> Bool {
            flow.start(action, authenticationRandom: auth) { sent.append($0) }
        }
        // 合成测试 tag 和长度，不代表车辆协议值。
        func response(_ n: UInt8) -> Data { Data([2, 4, 0x71, 1, 0, 0x72, 2, 1, n]) }
        let resultOK = Data([2, 3, 1, 1, 0])
        let resultFail = Data([2, 3, 1, 1, 5])

        // 0.71：挑战帧加密 + isRequest、非异步；动作帧额外带异步标志（官方 createRemoteVehicleControlCmd）。
        start(.unlock)
        check(sent.count == 1 && sent[0].msgId == 2 && sent[0].cmdId == 4)
        check(sent[0].encrypted && sent[0].isRequest && !sent[0].isAsync && flow.waiting)
        check(events.last! == "started:unlock")
        start()
        check(sent.count == 1 && messages.last!.contains("在途"))
        check(!flow.receive(Data([2, 5])) && flow.waiting)
        check(flow.receive(response(3)))
        check(sent.count == 2 && sent[1].cmdId == 3 && sent[1].msgId == 2)
        check(sent[1].tlv == Data([1, 3, 0, 1, 3]) && sent[1].encrypted && sent[1].isRequest && sent[1].isAsync)
        check(flow.hasPendingResult && events.last! == "actionSent:unlock" && flow.didUseAction)
        start()
        check(sent.count == 2 && messages.last!.contains("在途"))
        // 加密结果帧由 handle 解出后消费；00=成功。
        let block = Data(repeating: 0, count: 16)
        check(flow.handle(flags: IccdFramer.Flags.encrypted, payload: block) { _ in resultOK })
        check(!flow.hasPendingResult && events.last! == "result:ok" && messages.last!.contains("成功"))
        // 本轮连接动作已用，刷新挑战也必须重新连接。
        start()
        check(sent.count == 2 && messages.last!.contains("重新连接"))
        flow.reset()
        // 仅挑战（不动作）：不进入结果等待，不发动作帧。
        start(nil)
        check(sent.count == 3 && sent[2].cmdId == 4 && !sent[2].isAsync)
        check(flow.receive(response(4)))
        check(sent.count == 3 && !flow.waiting && !flow.hasPendingResult && events.last! == "challengeOk:none")
        check(messages.last!.contains("单独挑战"))
        flow.reset()
        // 重复随机数拒绝，并要求重新连接。
        start()
        check(flow.receive(response(4)))
        check(sent.count == 4 && messages.last!.contains("重复") && events.last! == "failed:challenge")
        start()
        check(sent.count == 4 && messages.last!.contains("重新连接"))
        // 格式错误：均要求重新连接，不重试。
        for invalid in [Data([2, 4]), Data([2, 4, 1, 1, 0]), Data(response(5).dropLast()),
                        response(5) + Data([0]), Data([2, 4, 1, 1, 1, 0x72, 2, 1, 5]),
                        Data([2, 4, 1, 1, 0, 7, 2, 1, 5]), Data([2, 4, 1, 1, 0, 0x72, 1, 5])] {
            flow.reset()
            let previous = sent.count
            start()
            flow.receive(invalid)
            check(!flow.waiting && sent.count == previous + 1 && messages.last!.contains("格式"))
            check(events.last! == "failed:challenge")
            start()
            check(sent.count == previous + 1 && messages.last!.contains("重新连接"))
        }
        // 过期响应（时间推进越过 5 秒）→ 超时并要求重连。
        flow.reset()
        start()
        time = 6
        check(flow.receive(response(5)))
        check(!flow.waiting && messages.last!.contains("过期") && events.last! == "timeout:challenge")
        start()
        check(messages.last!.contains("重新连接"))
        // 主动超时。
        flow.reset()
        start()
        let beforeExpire = sent.count
        flow.expire()
        flow.receive(response(6))
        check(sent.count == beforeExpire && !flow.waiting && messages.last!.contains("超时"))
        check(events.last! == "timeout:challenge")
        // 各动作映射到官方 TLV；动作后结果 00 成功。
        time = 0
        func actionRound(_ action: IccdCommands.RKEAction, random n: UInt8, tag: UInt8, prefix: UInt8?) {
            flow.reset()
            start(action)
            let before = sent.count
            check(flow.receive(response(n)))
            check(sent.count == before + 1 && sent.last!.cmdId == 3 && sent.last!.encrypted && sent.last!.isRequest && sent.last!.isAsync)
            let rnd: [UInt8] = [1, n]
            let value: [UInt8]
            if let prefix { value = [prefix] + rnd } else { value = rnd }
            check(sent.last!.tlv == Data([tag, UInt8(value.count)] + value))
            check(flow.handle(flags: 0, payload: resultOK) { _ in nil })
            check(!flow.hasPendingResult && events.last! == "result:ok")
        }
        actionRound(.unlock, random: 7, tag: 1, prefix: 0)
        actionRound(.lock, random: 8, tag: 1, prefix: 1)
        actionRound(.trunkUnlock, random: 9, tag: 2, prefix: 0)
        actionRound(.trunkLock, random: 10, tag: 2, prefix: 1)
        actionRound(.search, random: 11, tag: 3, prefix: nil)
        // 失败结果值（非 00）→ result:fail，不当作成功。
        flow.reset()
        start(.unlock)
        check(flow.receive(response(12)))
        check(flow.handle(flags: 0, payload: resultFail) { _ in nil })
        check(!flow.hasPendingResult && events.last! == "result:fail" && messages.last!.contains("失败"))
        // 结果等待超时。
        flow.reset()
        time = 0
        start(.lock)
        check(flow.receive(response(13)))
        check(flow.hasPendingResult)
        time = 6
        flow.expireResult()
        check(!flow.hasPendingResult && events.last! == "timeout:result" && messages.last!.contains("超时"))
        start()
        check(messages.last!.contains("重新连接"))
        flow.reset()
        // 加密挑战响应：解密失败→failed；解密成功→进入动作帧。
        time = 0
        start()
        check(flow.handle(flags: IccdFramer.Flags.encrypted, payload: block) { _ in nil })
        check(!flow.waiting && events.last! == "failed:challenge" && messages.last!.contains("解密失败"))
        start()
        check(messages.last!.contains("重新连接"))
        flow.reset()
        start(.unlock)
        check(flow.handle(flags: IccdFramer.Flags.encrypted, payload: block) { _ in response(14) })
        check(sent.last!.tlv == Data([1, 3, 0, 1, 14]) && sent.last!.isAsync)
        check(flow.handle(flags: 0, payload: resultOK) { _ in nil })
        // 0.77：实车 02/04 响应 flags=0x18（带 isRequest 位）也必须由 RKE 消费；生产用无 tag/len 约束的 RKEFlow。
        // 非 02/03 帧在等待结果时不被当作结果。
        var realMessages = [String]()
        var realSent = [RKEFlow.Command]()
        var realEvents = [String]()
        let realFlow = RKEFlow(now: { time }, onEvent: { event in
            switch event {
            case .started(let action): realEvents.append("started:\(action.map { IccdCommands.rkeToken($0) } ?? "none")")
            case .challengeOk(let action): realEvents.append("challengeOk:\(action.map { IccdCommands.rkeToken($0) } ?? "none")")
            case .actionSent(let action): realEvents.append("actionSent:\(IccdCommands.rkeToken(action))")
            case .result(let ok, _): realEvents.append(ok ? "result:ok" : "result:fail")
            case .timedOut(let stage): realEvents.append("timeout:\(stage)")
            case .failed(let stage): realEvents.append("failed:\(stage)")
            }
        }) { realMessages.append($0) }
        let realChallenge = Data([2, 4, 0, 1, 0, 1, 4, 0x95, 0xE3, 0x28, 0x83])
        realFlow.start(.lock, authenticationRandom: Data([9, 9])) { realSent.append($0) }
        check(realFlow.waiting && realSent.count == 1)
        let realBlock = Data(repeating: 0, count: 16)
        check(realFlow.handle(flags: IccdFramer.Flags.encrypted | IccdFramer.Flags.isRequest, payload: realBlock) { _ in realChallenge })
        check(realSent.count == 2 && realSent.last!.cmdId == 3 && realSent.last!.tlv == Data([1, 5, 1, 0x95, 0xE3, 0x28, 0x83]))
        check(realEvents.last! == "actionSent:lock" && realFlow.hasPendingResult)
        check(!realFlow.handle(flags: 0, payload: Data([2, 5, 1, 1, 0])) { _ in nil })
        check(realFlow.hasPendingResult)
        check(realFlow.handle(flags: 0, payload: Data([2, 3])) { _ in nil })
        check(!realFlow.hasPendingResult && realEvents.last! == "failed:result")
        flow.reset()
        // 发送抛错：挑战失败 / 动作发送失败均要求重连。
        enum Failure: Error { case transport }
        flow.start(.search, authenticationRandom: auth) { _ in throw Failure.transport }
        check(!flow.waiting && messages.last!.contains("发送失败") && events.last! == "failed:challenge")
        flow.reset()
        flow.start(.search, authenticationRandom: auth) { command in
            if command.cmdId == 3 {
                start()
                throw Failure.transport
            }
        }
        check(flow.waiting)
        check(flow.receive(response(16)))
        check(!flow.waiting && !flow.hasPendingResult && messages.last!.contains("作废"))
        check(events.last! == "failed:action" && flow.didUseAction)
        start()
        check(messages.last!.contains("重新连接"))
        flow.reset()
        // 断开时等待结果作废。
        start(.unlock)
        check(flow.receive(response(17)))
        check(flow.hasPendingResult)
        flow.reset()
        check(!flow.hasPendingResult && messages.last!.contains("结果作废"))

        // 0.72：移动终端信息/标定数据解析与 02/06 官方回包格式
        let auxDict: [String: Any] = [
            "signature": "aabb", "personalizedData": "00100111",
            "phoneBrand": "4170706c65", "phoneModel": "6950686f6e6531372c31",
            "calibrationData": "010203"
        ]
        let aux = AuxiliaryInfo.from(dict: auxDict, source: "test")
        check(aux?.mobileTerminalReady == true)
        check(aux?.mobileTerminalMissingReason == nil)
        check(aux?.phoneBrandText == "Apple" && aux?.phoneModelText == "iPhone17,1")
        let mobileReply = IccdCommands.mobileTerminalResponse(aux!)
        check(mobileReply != nil && mobileReply!.msgId == 2 && mobileReply!.cmdId == 6)
        check(mobileReply!.encrypted && !mobileReply!.isRequest && !mobileReply!.isAsync)
        check(mobileReply!.tlv.hexString == "0001000119aabb001001114170706c656950686f6e6531372c3103010203")
        let incomplete = AuxiliaryInfo.from(dict: ["signature": "aabb", "personalizedData": "00100111"], source: "test")
        check(incomplete?.mobileTerminalMissingReason == "no_phoneBrand")
        check(IccdCommands.mobileTerminalResponse(incomplete!) == nil)
        let extraInfo = AuxiliaryInfo.from(dict: ["signatureSupp": "aa", "calibrationDataSupp": "bbcc"], source: "test")!
        check(extraInfo.extraCalibrationReady)
        let extraReply = IccdCommands.extraCalibrationResponse(extraInfo)!
        check(extraReply.msgId == 2 && extraReply.cmdId == 6 && extraReply.encrypted && !extraReply.isRequest && !extraReply.isAsync)
        check(extraReply.tlv.hexString == "0001000403aabbcc")
        check(!AuxiliaryInfo.isExtraCalibrationRequest("030100"))
        check(AuxiliaryInfo.isExtraCalibrationRequest("04") && AuxiliaryInfo.isExtraCalibrationRequest("0304"))
        let keyBody = "{\"code\":0,\"data\":{\"kr\":{\"keyId\":\"K1\",\"vin\":\"TESTVIN0000000001\"},\"auxiliaryInfo\":{\"signature\":\"aabb\",\"personalizedData\":\"00100111\",\"phoneBrand\":\"4170706c65\",\"phoneModel\":\"6950686f6e6531372c31\",\"calibrationData\":\"010203\"}}}"
        let keyAux = AuxiliaryInfo.fromKeyResponse(body: keyBody, keyId: "K1", vin: "TESTVIN0000000001")
        check(keyAux?.mobileTerminalReady == true && keyAux?.signature == "aabb" && keyAux?.source == "keyResponse")
        check(AuxiliaryInfo.fromKeyResponse(body: keyBody, keyId: "OTHER", vin: "TESTVIN0000000001") == nil)
        let calBody = "{\"code\":0,\"data\":{\"signatureSupp\":\"aa\",\"calibrationDataSupp\":\"bbcc\",\"commonCalibrationData\":[{\"sensitivityLevel\":\"2\",\"signature\":\"11\",\"calibrationData\":\"22\"},{\"sensitivityLevel\":3,\"signature\":\"33\",\"personalizedData\":\"00100111\",\"phoneBrand\":\"4170706c65\",\"phoneModel\":\"6950686f6e6531372c31\",\"calibrationData\":\"44\"}]}}"
        let calAux = AuxiliaryInfo.fromCalibrationResponse(body: calBody, base: aux)
        check(calAux?.sensitivityLevel == "3" && calAux?.signature == "33" && calAux?.calibrationData == "44")
        check(calAux?.mobileTerminalReady == true && calAux?.source == "profile")
        check(calAux?.signatureSupp == "aa" && calAux?.calibrationDataSupp == "bbcc" && calAux?.extraCalibrationReady == true)
        let calFallback = AuxiliaryInfo.fromCalibrationResponse(
            body: "{\"code\":0,\"data\":{\"commonCalibrationData\":[{\"sensitivityLevel\":\"3\",\"signature\":\"33\"}]}}", base: aux)
        check(calFallback?.signature == "33" && calFallback?.calibrationData == "010203" && calFallback?.mobileTerminalReady == true)
        check(AuxiliaryInfo.fromCalibrationResponse(body: "{\"code\":0,\"data\":{}}", base: nil) == nil)
        // 0.90：保留 5 档 commonCalibrationData；按档位取资料，缺失字段用 base / 其他档补齐。
        let calProfiles = AuxiliaryInfo.calibrationProfiles(from: calBody, base: aux)
        check(calProfiles.count == 2)
        check(calProfiles[2]?.signature == "11" && calProfiles[2]?.calibrationData == "22" && calProfiles[2]?.sensitivityLevel == "2")
        check(calProfiles[2]?.personalizedData == "00100111" && calProfiles[2]?.phoneModel == "6950686f6e6531372c31" && calProfiles[2]?.mobileTerminalReady == true)
        check(calProfiles[3]?.signature == "33" && calProfiles[3]?.calibrationData == "44")
        check(AuxiliaryInfo.calibrationProfiles(from: "{\"code\":0,\"data\":{}}", base: nil).isEmpty)
        // 0.87：云端 personalizedData 可能是十六进制字节（"27"），80/10 与标定请求需要 8 位二进制串（"00100111"）。
        let hexAux = AuxiliaryInfo.from(dict: [
            "signature": "aabb", "personalizedData": "27",
            "phoneBrand": "4170706c65", "phoneModel": "6950686f6e6531372c31",
            "calibrationData": "010203"
        ], source: "test")!
        check(hexAux.mobileTerminalReady == true)
        check(hexAux.personalizedDataText == "00100111")
        check(AuxiliaryInfo.binaryPersonalized("00100111") == "00100111")
        check(AuxiliaryInfo.binaryPersonalized("27") == "00100111")
        check(AuxiliaryInfo.binaryPersonalized("zz") == nil)
        let personalized = IccdCommands.personalizedRequest(hexAux.personalizedDataText)
        check(personalized != nil && personalized!.msgId == 0x80 && personalized!.cmdId == 0x10)
        check(personalized!.encrypted && personalized!.isRequest && !personalized!.isAsync)
        check(personalized!.tlv.hexString == "010127")
        check(IccdCommands.personalizedRequest("27") == nil)
        // 0.76：车端 RTC/白名单响应 03/04 同步 ACK 与 03/05 异步响应
        let rtcAck3 = IccdCommands.rtcResSync(type: 3)
        check(rtcAck3.msgId == 3 && rtcAck3.cmdId == 4 && rtcAck3.encrypted && !rtcAck3.isRequest && !rtcAck3.isAsync)
        check(rtcAck3.tlv.hexString == "0001000103030100")
        let rtcAck1 = IccdCommands.rtcResSync(type: 1)
        check(rtcAck1.tlv.hexString == "0001000103010100" && !rtcAck1.encrypted)
        let rtcAsync3 = IccdCommands.rtcResAsync(type: 3, signatureHex: "aabb")!
        check(rtcAsync3.msgId == 3 && rtcAsync3.cmdId == 5 && rtcAsync3.encrypted && rtcAsync3.isRequest && !rtcAsync3.isAsync)
        check(rtcAsync3.tlv.hexString == "01040302aabb")
        let rtcAsync1 = IccdCommands.rtcResAsync(type: 1, signatureHex: "00")!
        check(rtcAsync1.tlv.hexString == "0103010100" && !rtcAsync1.encrypted)
        check(IccdCommands.rtcResAsync(type: 3, signatureHex: "zz") == nil)

        // 0.65：ICCE 版本咨询响应（02/08）按官方 createObtainPhoneICCECmd：APDU = 000100 + 01 02 01 00
        let ver = IccdCommands.icceVersionResponse()
        check(ver.msgId == 0x02 && ver.cmdId == 0x08 && !ver.encrypted && !ver.isRequest)
        check(Array(ver.tlv) == [0x00, 0x01, 0x00, 0x01, 0x02, 0x01, 0x00])
        let verFrame = IccdFramer.frames(msgId: ver.msgId, cmdId: ver.cmdId, payload: Data([ver.msgId, ver.cmdId]) + ver.tlv,
                                         encrypted: ver.encrypted, isRequest: ver.isRequest, isAsync: false)[0]
        check(verFrame.count == 16 && verFrame[0] == 0x5A && verFrame[1] == 0 && verFrame[2] == 0x0B && verFrame[3] == 0 && verFrame[4] == 0)
        let verParsed = IccdFramer.parse(verFrame)
        check(verParsed?.payload == Data([0x02, 0x08, 0x00, 0x01, 0x00, 0x01, 0x02, 0x01, 0x00]))
        // 0.68：车端状态/认证结果通知回执（3/02）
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
