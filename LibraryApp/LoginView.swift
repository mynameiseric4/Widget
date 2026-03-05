import SwiftUI

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Library Card Number", text: $appState.cardNumber)
                        .keyboardType(.numberPad)
                        .autocorrectionDisabled()
                    SecureField("PIN", text: $appState.pin)
                        .keyboardType(.numberPad)
                } header: {
                    Text("Seattle Public Library")
                } footer: {
                    Text("Your credentials are only used to log in to seattle.bibliocommons.com and are never stored on any server.")
                        .font(.caption)
                }

                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.callout)
                    }
                }

                Section {
                    Button {
                        Task { await login() }
                    } label: {
                        if isLoading {
                            HStack {
                                ProgressView()
                                Text("Logging in...")
                            }
                        } else {
                            Text("Log In")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(appState.cardNumber.isEmpty || appState.pin.isEmpty || isLoading)
                }
            }
            .navigationTitle("Sign In")
        }
    }

    private func login() async {
        isLoading = true
        errorMessage = nil
        appState.saveCardNumber()
        do {
            try await LibraryService.shared.login(cardNumber: appState.cardNumber, pin: appState.pin)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
