import Foundation

@Observable
class BookViewModel {
    
    var arrBooks = [Book]()
    
    init() {
        arrBooks = load("activities.json")
    }
    
    
    func addBook(title: String, category: String, symbol: String, startTime: String, speaker: String, location: String, remainingSeats: Int) {
        let book = Book(id: UUID(), title: title, category: category, symbol: symbol, startTime: startTime, speaker: speaker, location: location, remainingSeats: remainingSeats
        )
        arrBooks.append(book)
    }
    
    func load<T: Decodable>(_ filename: String) -> T {
        let data: Data

        guard let file = Bundle.main.url(forResource: filename, withExtension: nil)
            else {
                fatalError("Couldn't find \(filename) in main bundle.")
        }

        do {
            data = try Data(contentsOf: file)
        } catch {
            fatalError("Couldn't load \(filename) from main bundle:\n\(error)")
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            fatalError("Couldn't parse \(filename) as \(T.self):\n\(error)")
        }
    }
    
    func update(_ book: Book) throws {
        guard let i = arrBooks.firstIndex(where: { $0.id == book.id }) else { return }
        arrBooks[i].remainingSeats -= 1
    }
}
