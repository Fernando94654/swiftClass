# Exam review (checkpoint 2: activities)

_From: `../exam/` (submitted code) and the professor's feedback_

## Task

- Load `activities.json`; list title, category, start time, SF Symbol and remaining seats.
- Handle load/parse errors with clear messages.
- Tap an activity → detail screen with a button to register.
- Registration sheet: full name and email (both required).
- One email can register to at most 3 activities: "Ya tienes 3 actividades registradas, es el máximo permitido".
- On success: decrease seats, show confirmation, main list shows the new count.
- Everything in memory (no SwiftData).

## Grade

| Criterion | Points |
|---|---|
| Activity list | 10 |
| JSON data | 20 |
| Errors and user messages | 10 |
| MVVM | 10 |
| Sheet for registration | 20 |
| Name and email required | 10 |
| Max 3 activities per email | 10 |
| Seats decrease on main screen | 0 |
| UI/UX bonus | +3 |

## What was actually wrong

- **Error handling:** `load` uses `fatalError`, so a missing or bad JSON crashes the app; the user never sees a message.
- **3-activity rule:** not implemented; emails are never stored.
- **Seats:** `update` does decrement the array (and the main list redraws), but:
  1. `BookDetailView` shows `book.remainingSeats` (stale copy) instead of `current.remainingSeats`.
  2. `save()` then `dismiss()` run back to back, so the "Registro exitoso" alert never shows.
  3. No check for 0 seats; the count can go negative. `update` is `throws` but never throws.
- **Minor:** Save uses `.cancellationAction` (should be `.confirmationAction`); JSON `id` ignored in favor of `UUID()`; `showError` names a success alert.

## Fix

### 1. ViewModel: load errors, registrations, rules

```swift
enum AppError: LocalizedError {
    case fileNotFound, invalidJSON, noSeats, limitReached, alreadyRegistered
    var errorDescription: String? {
        switch self {
        case .fileNotFound: "No se encontró el archivo de actividades"
        case .invalidJSON: "El archivo de actividades tiene un formato inválido"
        case .noSeats: "No hay cupos disponibles"
        case .limitReached: "Ya tienes 3 actividades registradas, es el máximo permitido"
        case .alreadyRegistered: "Ya estás registrado en esta actividad"
        }
    }
}

@Observable
class BookViewModel {
    var arrBooks = [Book]()
    var errorMessage: String?
    private var registrations: [String: Set<UUID>] = [:]  // email -> activity ids, in memory

    init() {
        do { arrBooks = try load("activities.json") }
        catch { errorMessage = error.localizedDescription }
    }

    func load<T: Decodable>(_ filename: String) throws -> T {
        guard let url = Bundle.main.url(forResource: filename, withExtension: nil) else { throw AppError.fileNotFound }
        let data = try Data(contentsOf: url)
        do { return try JSONDecoder().decode(T.self, from: data) }
        catch { throw AppError.invalidJSON }
    }

    func register(_ book: Book, email: String) throws {
        let key = Book.clean(email).lowercased()
        guard let i = arrBooks.firstIndex(where: { $0.id == book.id }) else { return }
        let mine = registrations[key, default: []]
        guard arrBooks[i].remainingSeats > 0 else { throw AppError.noSeats }
        guard !mine.contains(book.id) else { throw AppError.alreadyRegistered }
        guard mine.count < 3 else { throw AppError.limitReached }
        arrBooks[i].remainingSeats -= 1
        registrations[key, default: []].insert(book.id)
    }
}
```

### 2. AddBookSheet: show result, dismiss only after OK

```swift
@State private var alertMessage = ""
@State private var showAlert = false
@State private var success = false

// toolbar
ToolbarItem(placement: .confirmationAction) {
    Button("Save") {
        do {
            try bookVM.register(book, email: email)
            success = true
            alertMessage = "Registro exitoso"
        } catch {
            success = false
            alertMessage = error.localizedDescription
        }
        showAlert = true
    }
    .disabled(!Book.isValid(name) || !Book.isValid(email))
}

// on the Form
.alert(alertMessage, isPresented: $showAlert) {
    Button("OK") { if success { dismiss() } }
}
```

### 3. BookDetailView: live value, block when full

```swift
Text("Cupos disponibles: \(current.remainingSeats)")
// ...
Button("Registrarse", systemImage: "plus") { isShowingAddSheet = true }
    .disabled(current.remainingSeats == 0)
```

### 4. ContentView: error screen instead of crash

```swift
if let msg = bookVM.errorMessage {
    ContentUnavailableView("Error", systemImage: "exclamationmark.triangle", description: Text(msg))
} else {
    List { /* same as before */ }
}
```

> **Interview point:** single source of truth. The array lives in the `@Observable` view model; `ContentView` reads `arrBooks`, so changing `remainingSeats` redraws the rows. Views look up their item by `id` (`current`) instead of keeping their own copy.
