import SwiftUI

struct LibrosListView: View {
    let session: SessionViewModel
    @State private var viewModel: LibrosViewModel

    init(session: SessionViewModel, service: LibroServicing = APILibroService()) {
        self.session = session
        _viewModel = State(initialValue: LibrosViewModel(
            service: service,
            onSessionExpired: { [weak session] in session?.handleSessionExpired() }
        ))
    }

    var body: some View {
        NavigationStack {
            librosList
                .navigationTitle("Books")
                .toolbar { toolbarContent }
                .task { await viewModel.loadLibros() }
                .refreshable { await viewModel.loadLibros() }
                .sheet(isPresented: $viewModel.isFormPresented) {
                    LibroFormView(viewModel: viewModel)
                }
                .errorAlert(message: $viewModel.errorMessage)
        }
    }

    private var librosList: some View {
        List {
            ForEach(viewModel.libros) { libro in
                Button {
                    viewModel.startEditing(libro)
                } label: {
                    LibroRow(libro: libro)
                }
                .tint(.primary)
            }
            .onDelete { offsets in
                Task { await viewModel.delete(at: offsets) }
            }
        }
        .overlay { emptyOrLoadingState }
    }

    @ViewBuilder
    private var emptyOrLoadingState: some View {
        if viewModel.libros.isEmpty {
            if viewModel.isLoading {
                ProgressView()
            } else {
                ContentUnavailableView(
                    "No books yet",
                    systemImage: "books.vertical",
                    description: Text("Tap + to add your first book.")
                )
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Log out") { session.logout() }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                viewModel.startCreating()
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("Add book")
        }
    }
}

// One row of the list: title and author
struct LibroRow: View {
    let libro: Libro

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(libro.titulo).font(.headline)
            Text(libro.autor).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

#Preview {
    LibrosListView(session: SessionViewModel(), service: InMemoryLibroService())
}
