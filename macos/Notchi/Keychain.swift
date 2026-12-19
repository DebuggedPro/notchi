import CommonCrypto
import Foundation
import Security

enum KeychainStore {
    static func set(_ data: Data, service: String, account: String) {
        delete(service: service, account: account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func get(service: String, account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess else { return nil }
        return item as? Data
    }

    static func delete(service: String, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum PasswordVault {
    private static let service = "com.nitinkanish.notchi.lock"
    private static let iterations = 120_000

    struct Record: Codable {
        var salt: Data
        var hash: Data
        var iterations: Int
    }

    static var isSet: Bool { KeychainStore.get(service: service, account: "password") != nil }

    static func set(password: String) {
        var salt = Data(count: 16)
        salt.withUnsafeMutableBytes { raw in
            _ = SecRandomCopyBytes(kSecRandomDefault, 16, raw.baseAddress!)
        }
        let hash = derive(password: password, salt: salt, iterations: iterations)
        let record = Record(salt: salt, hash: hash, iterations: iterations)
        if let data = try? JSONEncoder().encode(record) {
            KeychainStore.set(data, service: service, account: "password")
        }
    }

    static func verify(password: String) -> Bool {
        guard let data = KeychainStore.get(service: service, account: "password"),
              let record = try? JSONDecoder().decode(Record.self, from: data) else { return false }
        let hash = derive(password: password, salt: record.salt, iterations: record.iterations)
        return constantTimeEquals(hash, record.hash)
    }

    static func clear() {
        KeychainStore.delete(service: service, account: "password")
    }

    private static func derive(password: String, salt: Data, iterations: Int) -> Data {
        let passwordData = Data(password.utf8)
        var derived = Data(count: 32)
        _ = derived.withUnsafeMutableBytes { derivedBytes in
            salt.withUnsafeBytes { saltBytes in
                passwordData.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.bindMemory(to: Int8.self).baseAddress,
                        passwordData.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        derivedBytes.bindMemory(to: UInt8.self).baseAddress,
                        32
                    )
                }
            }
        }
        return derived
    }

    private static func constantTimeEquals(_ lhs: Data, _ rhs: Data) -> Bool {
        guard lhs.count == rhs.count else { return false }
        var difference: UInt8 = 0
        for pair in zip(lhs, rhs) { difference |= pair.0 ^ pair.1 }
        return difference == 0
    }
}
