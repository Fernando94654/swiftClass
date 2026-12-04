import SwiftUI

struct BookDetailView: View {
    
    let book : Book
    let bookVM : BookViewModel
    @State private var isShowingAddSheet = false
    
    var current : Book {
        bookVM.arrBooks.first(where: { $0.id == book.id }) ?? book
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .bottom) {
                    Image(systemName: book.symbol).resizable().scaledToFit()
                    
                    Text(book.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.black.opacity(0.6))
                }
                
                Text("Category: \(book.category)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Start Time: \(book.startTime)")
                Text("Speaker: \(book.speaker)")
                Text("Location: \(book.location)")
                Text("Cupos disponibles: \(book.remainingSeats)")
                
                
            }
            .padding()
        }
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Registrarse", systemImage: "plus") {
                isShowingAddSheet = true
            }
        }
        .sheet(isPresented: $isShowingAddSheet) {
            AddBookSheet(book:book, bookVM: bookVM)
        }
    }
}

