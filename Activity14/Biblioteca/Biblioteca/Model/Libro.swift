import Foundation

// A book as returned by the API
struct Libro: Codable, Identifiable, Hashable {
    let id: Int
    var titulo: String
    var autor: String
}

// Fields sent to create or update a book
struct LibroInput: Codable, Equatable {
    let titulo: String
    let autor: String
}
