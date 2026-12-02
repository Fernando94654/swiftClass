import SwiftUI

struct LoginView: View {
    @Bindable var session: SessionViewModel

    var body: some View {
        NavigationStack {
            Form {
                credentialsSection
                loginButtonSection
            }
            .navigationTitle("Biblioteca")
            .errorAlert(message: $session.errorMessage)
        }
    }

    private var credentialsSection: some View {
        Section("Account") {
            TextField("Email", text: $session.email)
                .textContentType(.username)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            SecureField("Password", text: $session.password)
                .textContentType(.password)
        }
    }

    private var loginButtonSection: some View {
        Section {
            Button {
                Task { await session.login() }
            } label: {
                if session.isLoading {
                    ProgressView().frame(maxWidth: .infinity)
                } else {
                    Text("Log in").frame(maxWidth: .infinity)
                }
            }
            .disabled(session.isLoading)
        } footer: {
            Text(SecurityMode.label)
        }
    }
}

#Preview {
    LoginView(session: SessionViewModel())
}
