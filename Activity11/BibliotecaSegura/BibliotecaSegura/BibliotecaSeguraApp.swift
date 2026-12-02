import SwiftUI

@main
struct BibliotecaSeguraApp: App {
    @State private var session = SessionViewModel()

    var body: some Scene {
        WindowGroup {
            RootView(session: session)
        }
    }
}

// Shows the login or the book list depending on the session
struct RootView: View {
    let session: SessionViewModel

    var body: some View {
        if session.isLoggedIn {
            LibrosListView(session: session)
        } else {
            LoginView(session: session)
        }
    }
}
