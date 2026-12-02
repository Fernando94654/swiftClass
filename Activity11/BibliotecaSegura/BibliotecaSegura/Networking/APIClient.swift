import Foundation

// Sends requests to the API over HTTPS (session delegate chosen by SecurityMode) and turns failures into AppError
final class APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(session: URLSession = URLSession(
        configuration: .ephemeral,
        delegate: SecurityMode.makeSessionDelegate(),
        delegateQueue: nil
    )) {
        self.session = session
    }

    // Sends the request and decodes the JSON response
    func send<Response: Decodable>(_ endpoint: Endpoint) async throws -> Response {
        let data = try await perform(endpoint)
        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw AppError.invalidResponse
        }
    }

    // Sends the request when no response body is expected (e.g. DELETE returns 204)
    func send(_ endpoint: Endpoint) async throws {
        _ = try await perform(endpoint)
    }

    private func perform(_ endpoint: Endpoint) async throws -> Data {
        let request = try makeRequest(for: endpoint)
        let (data, response) = try await load(request)
        try validate(response, data: data, sentToken: endpoint.requiresAuth)
        return data
    }

    private func makeRequest(for endpoint: Endpoint) throws -> URLRequest {
        guard let url = URL(string: APIConfig.baseURL + endpoint.path) else {
            throw AppError.invalidRequest
        }
        var request = URLRequest(url: url, timeoutInterval: APIConfig.timeout)
        request.httpMethod = endpoint.method.rawValue
        if let body = endpoint.body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encode(body)
        }
        if endpoint.requiresAuth {
            request.setValue("Bearer \(try bearerToken())", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func encode(_ body: any Encodable) throws -> Data {
        do {
            return try encoder.encode(body)
        } catch {
            throw AppError.invalidRequest
        }
    }

    private func bearerToken() throws -> String {
        guard let token = TokenStore.load() else { throw AppError.sessionExpired }
        return token
    }

    private func load(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch let error as URLError {
            // A cancelled task (e.g. leaving the screen) is not shown to the user
            if Task.isCancelled { throw CancellationError() }
            throw AppError(urlError: error)
        }
    }

    private func validate(_ response: URLResponse, data: Data, sentToken: Bool) throws {
        guard let http = response as? HTTPURLResponse else { throw AppError.invalidResponse }
        guard !(200...299).contains(http.statusCode) else { return }
        let serverMessage = try? decoder.decode(APIErrorBody.self, from: data).error
        throw AppError(statusCode: http.statusCode, serverMessage: serverMessage, sentToken: sentToken)
    }
}
