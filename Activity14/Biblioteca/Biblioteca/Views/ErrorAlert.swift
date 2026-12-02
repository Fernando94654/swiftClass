import SwiftUI

// Shared alert that shows a descriptive error message while it is not nil
struct ErrorAlert: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content.alert("Something went wrong", isPresented: isPresented) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(message ?? "")
        }
    }

    private var isPresented: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { isShown in if !isShown { message = nil } }
        )
    }
}

extension View {
    func errorAlert(message: Binding<String?>) -> some View {
        modifier(ErrorAlert(message: message))
    }
}
