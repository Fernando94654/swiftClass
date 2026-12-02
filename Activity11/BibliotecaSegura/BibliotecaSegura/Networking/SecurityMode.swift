import Foundation

// Phase switch: add INSECURE_MODE to Active Compilation Conditions to build the vulnerable Phase 1 app
enum SecurityMode {
#if INSECURE_MODE
    static let label = "Phase 1 · INSECURE build"
    static func makeSessionDelegate() -> URLSessionDelegate { InsecureSessionDelegate() }
#else
    static let label = "Phase 3 · Secure build"
    static func makeSessionDelegate() -> URLSessionDelegate { PinnedSessionDelegate() }
#endif
}
