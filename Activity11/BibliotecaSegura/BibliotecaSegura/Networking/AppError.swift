import Foundation

// Every error the user can see, each with a descriptive message
enum AppError: LocalizedError, Equatable {
    case invalidInput(String)
    case invalidCredentials
    case sessionExpired
    case rejectedByServer(String)
    case forbidden
    case notFound
    case serverError
    case noConnection
    case untrustedServer
    case invalidRequest
    case invalidResponse
    case tokenNotSaved

    var errorDescription: String? {
        switch self {
        case .invalidInput(let message): return message
        case .invalidCredentials: return "The email or password is incorrect."
        case .sessionExpired: return "Your session expired, please log in again."
        case .rejectedByServer(let message): return "The server rejected the data: \(message)"
        case .forbidden: return "You don't have permission to do this."
        case .notFound: return "That book no longer exists. The list was refreshed."
        case .serverError: return "The server had a problem. Please try again in a moment."
        case .noConnection: return "Can't reach the server. Check that you are on the campus network or VPN."
        case .untrustedServer: return "The server's certificate could not be verified, so the connection was blocked for your security."
        case .invalidRequest: return "The app could not build the request."
        case .invalidResponse: return "The server sent a response the app could not read."
        case .tokenNotSaved: return "Your session could not be saved securely on this device."
        }
    }
}

extension AppError {
    // Maps a network failure to a user-facing error
    init(urlError: URLError) {
        switch urlError.code {
        case .cancelled, .serverCertificateUntrusted, .serverCertificateHasBadDate,
             .serverCertificateNotYetValid, .serverCertificateHasUnknownRoot,
             .secureConnectionFailed, .clientCertificateRejected:
            self = .untrustedServer
        default:
            self = .noConnection
        }
    }

    // Maps an HTTP error status to a user-facing error
    init(statusCode: Int, serverMessage: String?, sentToken: Bool) {
        switch statusCode {
        case 400: self = .rejectedByServer(serverMessage ?? "invalid data")
        case 401: self = sentToken ? .sessionExpired : .invalidCredentials
        case 403: self = .forbidden
        case 404: self = .notFound
        default: self = .serverError
        }
    }
}

// Turns any error into the text shown to the user; nil means "show nothing"
enum ErrorMessage {
    static func describe(_ error: Error) -> String? {
        if error is CancellationError { return nil }
        return (error as? LocalizedError)?.errorDescription
            ?? "Something unexpected happened. Please try again."
    }
}
