import Foundation

struct Book : Identifiable, Decodable {
    var id = UUID()
    var title: String
    var category: String
    var symbol: String
    var startTime : String
    var speaker : String
    var location: String
    var remainingSeats: Int
    
    enum CodingKeys: String, CodingKey {
        case title
        case category
        case symbol
        case startTime
        case speaker
        case location
        case remainingSeats
    }
    
    /// Removes spaces and line breaks at the start and end of a text
    static func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Business rule: a book needs a title
    static func isValid(_ title: String) -> Bool {
        !clean(title).isEmpty
    }
}
