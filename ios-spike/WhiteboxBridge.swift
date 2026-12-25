import Foundation

/// UAES / 梆梆 / 鼎翔白盒层的 iOS 接口。
/// Android 端由三个 so 实现：
///   - librelease_crypto_tool.so：bangcle wbsk 白盒 AES/SM4，setUUID + get_hex_key
///   - libDXWhiteBoxComm-2.2.7.so：鼎翔 DXWhiteBox encryptNative / decryptNative
///   - librc_tool.so：LibTomCrypt RSA 白盒变换 wb_encrypt_key / wb_decrypt_key
/// 服务端 car/btk/whiteBoxInitalize 返回 WhiteResponse(symList/asymList) 后交给本层初始化。
protocol WhiteboxEngine {
    var isReady: Bool { get }
    func setWhiteBoxInfo(symList: [[String: String]], asymList: [[String: String]]) -> Bool
    func encrypt(_ data: Data, keyName: String) throws -> Data
    func decrypt(_ data: Data, keyName: String) throws -> Data
}

enum WhiteboxError: LocalizedError {
    case notPorted
    var errorDescription: String? {
        "白盒 so 尚未移植到 iOS；当前只能验证登录、白盒初始化与钥匙查询，不能完成 ICCE 蓝牙握手"
    }
}

/// 占位实现：让工程可编译、可跑网络验证；正式握手前需替换成 Swift/C 移植版。
final class PlaceholderWhitebox: WhiteboxEngine {
    private(set) var isReady = false
    private var sym: [[String: String]] = []
    private var asym: [[String: String]] = []

    func setWhiteBoxInfo(symList: [[String: String]], asymList: [[String: String]]) -> Bool {
        self.sym = symList
        self.asym = asymList
        self.isReady = !symList.isEmpty || !asymList.isEmpty
        return isReady
    }

    func encrypt(_ data: Data, keyName: String) throws -> Data {
        throw WhiteboxError.notPorted
    }

    func decrypt(_ data: Data, keyName: String) throws -> Data {
        throw WhiteboxError.notPorted
    }
}
