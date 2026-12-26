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
