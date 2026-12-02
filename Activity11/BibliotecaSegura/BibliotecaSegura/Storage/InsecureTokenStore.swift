#if INSECURE_MODE
import Foundation

// WARNING: Phase 1 only. Stores the JWT as plain text in UserDefaults (Attack 2)
enum InsecureTokenStore {
    private static let key = "jwt_token"

    static func save(_ token: String) throws {
        UserDefaults.standard.set(token, forKey: key)
    }

    static func load() -> String? {
        UserDefaults.standard.string(forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
#endif
