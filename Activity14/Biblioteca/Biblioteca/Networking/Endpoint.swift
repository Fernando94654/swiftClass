import Foundation

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

// Describes one API request: path, method, optional JSON body and whether it needs the token
struct Endpoint {
    let path: String
    var method: HTTPMethod = .get
    var body: (any Encodable)? = nil
    var requiresAuth = true
}
