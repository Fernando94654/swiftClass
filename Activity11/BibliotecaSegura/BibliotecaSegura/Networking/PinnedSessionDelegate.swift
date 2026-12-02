import Foundation
import Security

// Trusts the server only if its certificate chains to the bundled local CA (certificate pinning)
final class PinnedSessionDelegate: NSObject, URLSessionDelegate {
    private let pinnedCA: SecCertificate? = PinnedSessionDelegate.loadBundledCA()

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge
    ) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust else {
            return (.performDefaultHandling, nil)
        }
        guard isTrusted(serverTrust, host: challenge.protectionSpace.host) else {
            return (.cancelAuthenticationChallenge, nil)
        }
        return (.useCredential, URLCredential(trust: serverTrust))
    }

    // Evaluates the chain against the pinned CA only, ignoring the system trust store
    private func isTrusted(_ serverTrust: SecTrust, host: String) -> Bool {
        guard let pinnedCA else { return false }
        SecTrustSetPolicies(serverTrust, SecPolicyCreateSSL(true, host as CFString))
        SecTrustSetAnchorCertificates(serverTrust, [pinnedCA] as CFArray)
        SecTrustSetAnchorCertificatesOnly(serverTrust, true)
        return SecTrustEvaluateWithError(serverTrust, nil)
    }

    // Reads Resources/ca.cer (DER); nil makes every connection fail as untrusted
    private static func loadBundledCA() -> SecCertificate? {
        guard let url = Bundle.main.url(forResource: "ca", withExtension: "cer"),
              let data = try? Data(contentsOf: url) else { return nil }
        return SecCertificateCreateWithData(nil, data as CFData)
    }
}
