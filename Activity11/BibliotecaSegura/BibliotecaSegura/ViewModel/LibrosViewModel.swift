import Foundation
import Observation

// State and logic of the book list and its create/edit form
@MainActor
@Observable
final class LibrosViewModel {
    private static let maxTextLength = 100

    private(set) var libros: [Libro] = []
    private(set) var isLoading = false
    var errorMessage: String?

    var isFormPresented = false
    var formTitulo = ""
    var formAutor = ""
    var formErrorMessage: String?
    private(set) var isSaving = false
    private(set) var editingLibro: Libro?

    private let service: LibroServicing
    private let onSessionExpired: @MainActor () -> Void

    init(service: LibroServicing = APILibroService(), onSessionExpired: @escaping @MainActor () -> Void = {}) {
        self.service = service
        self.onSessionExpired = onSessionExpired
    }

    var formTitle: String {
        editingLibro == nil ? "New book" : "Edit book"
    }

    func loadLibros() async {
        isLoading = true
        defer { isLoading = false }
        do {
            libros = try await service.fetchAll()
        } catch {
            errorMessage = await handle(error)
        }
    }

    func startCreating() {
        openForm(for: nil)
    }

    func startEditing(_ libro: Libro) {
        openForm(for: libro)
    }

    func cancelForm() {
        isFormPresented = false
    }

    func saveForm() async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await persist(try validatedInput())
            isFormPresented = false
            await loadLibros()
        } catch {
            formErrorMessage = await handle(error)
        }
    }

    func delete(at offsets: IndexSet) async {
        let selected = offsets.map { libros[$0] }
        for libro in selected {
            await delete(libro)
        }
    }

    func delete(_ libro: Libro) async {
        do {
            try await service.delete(id: libro.id)
            await loadLibros()
        } catch {
            errorMessage = await handle(error)
        }
    }

    private func openForm(for libro: Libro?) {
        editingLibro = libro
        formTitulo = libro?.titulo ?? ""
        formAutor = libro?.autor ?? ""
        formErrorMessage = nil
        isFormPresented = true
    }

    private func persist(_ input: LibroInput) async throws {
        if let editingLibro {
            _ = try await service.update(id: editingLibro.id, with: input)
        } else {
            _ = try await service.create(input)
        }
    }

    private func validatedInput() throws -> LibroInput {
        let titulo = formTitulo.trimmingCharacters(in: .whitespacesAndNewlines)
        let autor = formAutor.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !titulo.isEmpty else { throw AppError.invalidInput("The title is required.") }
        guard !autor.isEmpty else { throw AppError.invalidInput("The author is required.") }
        guard titulo.count <= Self.maxTextLength, autor.count <= Self.maxTextLength else {
            throw AppError.invalidInput("Title and author must be at most \(Self.maxTextLength) characters.")
        }
        return LibroInput(titulo: titulo, autor: autor)
    }

    // Expired sessions go back to login; a missing book refreshes the list
    private func handle(_ error: Error) async -> String? {
        switch error as? AppError {
        case .sessionExpired?:
            onSessionExpired()
            return nil
        case .notFound?:
            await loadLibros()
            return ErrorMessage.describe(error)
        default:
            return ErrorMessage.describe(error)
        }
    }
}
