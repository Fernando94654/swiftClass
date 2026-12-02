import Foundation

// Picks where the token lives: UserDefaults in Phase 1, Keychain in Phase 3
enum TokenStore {
#if INSECURE_MODE
    private typealias Backend = InsecureTokenStore
#else
    private typealias Backend = KeychainTokenStore
#endif

    static func save(_ token: String) throws { try Backend.save(token) }
    static func load() -> String? { Backend.load() }
    static func clear() { Backend.clear() }
}
