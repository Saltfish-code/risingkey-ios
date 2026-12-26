do {
    func parse(_ payload: String) -> LoginReply? {
        LoginReply(status: 200, body: "{\"data\":\(payload)}")
    }

    let nested = parse(#"{"loginData":{"token":"a","tenantCode":"b","userId":"001","swapToken":"unused"}}"#)
    precondition(nested?.credential == "a")
    precondition(nested?.tenantCode == "b")
    precondition(nested?.userId == "001")
    precondition(nested?.string("swapToken") == nil)

    let encoded = parse(#""{\"loginData\":{\"tenantCode\":\"b\",\"userId\":\"c\"}}""#)
    precondition(encoded?.tenantCode == "b" && encoded?.userId == "c")

    let direct = parse(#"{"tenantCode":"d","userId":"e","loginData":{"tenantCode":"b","userId":"c"}}"#)
    precondition(direct?.tenantCode == "d" && direct?.userId == "e")
    let fallback = parse(#"{"tenantCode":" ","userId":null,"loginData":{"tenantCode":"b","userId":"c"}}"#)
    precondition(fallback?.tenantCode == "b" && fallback?.userId == "c")

    for payload in [#"{"loginData":[]}"#, #"{"loginData":{"tenantCode":false,"userId":{}}}"#,
                    #"{"loginData":{"tenantCode":"a\r\nb","userId":" "}}"#] {
        let invalid = parse(payload)
        precondition(invalid != nil && invalid?.tenantCode == nil && invalid?.userId == nil)
    }
}

do {
    for stage in [LoginStage.idle, .codeSent, .awaitingExchange, .ready] {
        precondition(stage.sessionExpired(status: 401) == (stage == .awaitingExchange || stage == .ready))
        for status in [0, 200, 403, 500] {
            precondition(!stage.sessionExpired(status: status))
        }
        precondition(stage.requestFailure(timedOut: true).contains("超时"))
        precondition(stage.requestFailure(timedOut: false).contains("网络"))
    }
    precondition(LoginStage.awaitingExchange.requestFailure(timedOut: true).contains("重试凭证交换"))
    precondition(LoginStage.codeSent.requestFailure(timedOut: false).contains("重新输入验证码"))
    precondition([60.0, 0.01, 0, -1].map(LoginStage.remaining) == [60, 1, 0, 0])
    for body in ["", "null", "[]", #"{"data":"invalid"}"#, #"{"data":null}"#] {
        precondition(LoginReply(status: 200, body: body) == nil)
    }
    let malformed = LoginReply(status: 200, body: #"{"data":{"isSend":1,"token":false,"swapToken":" "}}"#)
    precondition(malformed?.sent == false && malformed?.credential == nil)
    precondition(malformed?.string("swapToken") == nil)
    precondition(LoginReply(status: 401, body: #"{"data":{"isSend":true}}"#) == nil)
}
