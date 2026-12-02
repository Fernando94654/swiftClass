import Foundation
import Observation

// Login state of the app: validates credentials, logs in and out
@MainActor
@Observable
final class SessionViewModel {
    var email = ""
    var password = ""
    var errorMessage: String?
    private(set) var isLoggedIn: Bool
    private(set) var isLoading = false

    private let authService: AuthServicing

    init(authService: AuthServicing = AuthService()) {
        self.authService = authService
        isLoggedIn = authService.hasSession
    }

    func login() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let validEmail = try validatedEmail()
            try validatePassword()
            try await authService.login(email: validEmail, password: password)
            password = ""
            isLoggedIn = true
        } catch {
            errorMessage = ErrorMessage.describe(error)
        }
    }

    func logout() {
        authService.logout()
        isLoggedIn = false
    }

    // Called when the API rejects the token: back to login with an explanation
    func handleSessionExpired() {
        logout()
        errorMessage = AppError.sessionExpired.errorDescription
    }

    private func validatedEmail() throws -> String {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AppError.invalidInput("The email is required.") }
        guard trimmed.contains("@") else { throw AppError.invalidInput("The email must contain @.") }
        return trimmed
    }

    private func validatePassword() throws {
        guard !password.isEmpty else { throw AppError.invalidInput("The password is required.") }
    }
}
