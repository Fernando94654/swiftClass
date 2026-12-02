import Foundation

// Body sent to POST /login
struct LoginRequest: Encodable {
    let email: String
    let password: String
}

// Response of POST /login
struct LoginResponse: Decodable {
    let token: String
    let tipo: String
    let expiraEn: String

    enum CodingKeys: String, CodingKey {
        case token, tipo
        case expiraEn = "expira_en"
    }
}

// Error body the API sends, e.g. {"error": "El libro no existe"}
struct APIErrorBody: Decodable {
    let error: String
}
