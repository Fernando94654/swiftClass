import SwiftUI

struct BookRowView: View {
    
    let book : Book
    
    var body: some View {
        HStack {
            Image(systemName: book.symbol).resizable().scaledToFit()
            
            VStack(alignment: .leading) {
                Text(book.title)
                    .font(.headline)
                Text(book.category)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Start Time: \(book.startTime)")
                Text("Cupos disponibles: \(book.remainingSeats)")
            }
        }
    }
}
