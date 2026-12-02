import SwiftUI

// Sheet used both to create and to edit a book
struct LibroFormView: View {
    @Bindable var viewModel: LibrosViewModel

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $viewModel.formTitulo)
                TextField("Author", text: $viewModel.formAutor)
            }
            .navigationTitle(viewModel.formTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .errorAlert(message: $viewModel.formErrorMessage)
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { viewModel.cancelForm() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
                Task { await viewModel.saveForm() }
            }
            .disabled(viewModel.isSaving)
        }
    }
}

#Preview {
    LibroFormView(viewModel: LibrosViewModel(service: InMemoryLibroService()))
}
