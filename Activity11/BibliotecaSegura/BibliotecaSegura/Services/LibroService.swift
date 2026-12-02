import Foundation

// Data operations for books; the ViewModel only knows this protocol
protocol LibroServicing {
    func fetchAll() async throws -> [Libro]
    func create(_ input: LibroInput) async throws -> Libro
    func update(id: Int, with input: LibroInput) async throws -> Libro
    func delete(id: Int) async throws
}

// Real implementation: CRUD on /libros of the API on the VM
struct APILibroService: LibroServicing {
    private let client: APIClient

    init(client: APIClient = .shared) {
        self.client = client
    }

    func fetchAll() async throws -> [Libro] {
        try await client.send(Endpoint(path: "/libros"))
    }

    func create(_ input: LibroInput) async throws -> Libro {
        try await client.send(Endpoint(path: "/libros", method: .post, body: input))
    }

    func update(id: Int, with input: LibroInput) async throws -> Libro {
        try await client.send(Endpoint(path: "/libros/\(id)", method: .put, body: input))
    }

    func delete(id: Int) async throws {
        try await client.send(Endpoint(path: "/libros/\(id)", method: .delete))
    }
}

// In-memory implementation used for Part 1 and SwiftUI previews
actor InMemoryLibroService: LibroServicing {
    private var libros: [Libro] = [
        Libro(id: 1, titulo: "Cien años de soledad", autor: "Gabriel García Márquez"),
        Libro(id: 2, titulo: "Pedro Páramo", autor: "Juan Rulfo")
    ]
    private var nextId = 3

    func fetchAll() async throws -> [Libro] {
        libros
    }

    func create(_ input: LibroInput) async throws -> Libro {
        let libro = Libro(id: nextId, titulo: input.titulo, autor: input.autor)
        nextId += 1
        libros.append(libro)
        return libro
    }

    func update(id: Int, with input: LibroInput) async throws -> Libro {
        guard let index = libros.firstIndex(where: { $0.id == id }) else { throw AppError.notFound }
        libros[index] = Libro(id: id, titulo: input.titulo, autor: input.autor)
        return libros[index]
    }

    func delete(id: Int) async throws {
        guard libros.contains(where: { $0.id == id }) else { throw AppError.notFound }
        libros.removeAll { $0.id == id }
    }
}
