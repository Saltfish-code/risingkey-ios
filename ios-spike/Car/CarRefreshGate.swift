import Foundation

/// ???????:????????? token,???? token ??????/??/loading?
/// ????? + ??????,????????????????????
struct CarRefreshGate: Equatable {
    struct Token: Equatable {
        let vehicleKey: String
        let sequence: Int
    }

    private(set) var active: Token?
    private(set) var isLoading = false
    private var sequence = 0

    mutating func begin(vehicleKey: String, showSpinner: Bool) -> Token {
        sequence += 1
        let token = Token(vehicleKey: vehicleKey, sequence: sequence)
        active = token
        isLoading = showSpinner
        return token
    }

    func isCurrent(_ token: Token) -> Bool { active == token }

    /// ?? true ??? token ????????,??????(loading ??)?
    @discardableResult
    mutating func finish(_ token: Token) -> Bool {
        guard active == token else { return false }
        active = nil
        isLoading = false
        return true
    }

    mutating func reset() {
        active = nil
        isLoading = false
    }
}
