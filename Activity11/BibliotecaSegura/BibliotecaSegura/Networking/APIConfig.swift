import Foundation

// Connection settings of the API behind Nginx on the VM
enum APIConfig {
    static let baseURL = "https://10.14.255.73"
    static let timeout: TimeInterval = 10
}
