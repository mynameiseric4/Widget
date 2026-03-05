import SwiftUI

struct ContentView: View {
    @StateObject private var libraryService = LibraryService.shared
    @EnvironmentObject var appState: AppState

    var body: some View {
        if libraryService.isAuthenticated {
            TabView {
                BookListView()
                    .tabItem {
                        Label("Books", systemImage: "books.vertical")
                    }

                HoldProgressView()
                    .tabItem {
                        Label("Holds", systemImage: "clock.badge.checkmark")
                    }

                accountTab
                    .tabItem {
                        Label("Account", systemImage: "person.circle")
                    }
            }
        } else {
            LoginView()
        }
    }

    private var accountTab: some View {
        NavigationStack {
            Form {
                Section("Signed In As") {
                    Text(appState.cardNumber)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button("Sign Out", role: .destructive) {
                        LibraryService.shared.logout()
                    }
                }
            }
            .navigationTitle("Account")
        }
    }
}
