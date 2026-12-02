import Foundation

// Logs in against POST /login and keeps the token in the Keychain
protocol AuthServicing {
    func login(email: String, password: String) async throws
    func logout()
    var hasSession: Bool { get }
}

struct AuthService: AuthServicing {
    private let client: APIClient

    init(client: APIClient = .shared) {
        self.client = client
    }

    var hasSession: Bool { TokenStore.load() != nil }

    func login(email: String, password: String) async throws {
        let endpoint = Endpoint(
            path: "/login",
            method: .post,
            body: LoginRequest(email: email, password: password),
            requiresAuth: false
        )
        let response: LoginResponse = try await client.send(endpoint)
        try TokenStore.save(response.token)
    }

    func logout() {
        TokenStore.clear()
    }
}
