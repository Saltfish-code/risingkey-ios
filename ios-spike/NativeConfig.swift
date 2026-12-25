import Foundation

/// 从 libnkcore.so 静态解出的 9 个客户端配置串（见 reverse/decrypt_nkcore.py）。
/// 这些属于该 APK 自带的客户端凭据，仅用于复刻同一客户端的协议。
enum NativeConfig {
    static let acpBase = "https://app-es33.z-onesoft.com/"
    static let capiAppKey = "56cf15a7d17545f5af5f7710b0bae10b"
    static let capiHmacKey = "rVfh/n3qz8Cdr3tyWdYeJBo8GlFqOUk8"
    static let capiBase = "https://capi.risingauto.com/"
    static let capiAesKey = "RMR3mP1qR7xL2nVz"
    static let capiPrivateKey = "e4b3db3f124c45c3981be242"
    static let acpSalt = "KsVvA65NXW"
    static let authorBase = "https://key.yurui.net.cn/"
    static let authorSecret = "10088edc22298250cb429dc789dbb151a229911772cb636d3da3ceeab8a26deb"
}
