import Foundation
import SwiftUI

@MainActor
class AppState: ObservableObject {
    @Published var books: [Book] = []
    @Published var holdResults: [BookHoldResult] = []
    @Published var isRunning = false
    @Published var cardNumber: String = ""
    @Published var pin: String = ""

    // Persisted credentials (stored in Keychain in production; UserDefaults for simplicity)
    private let cardKey = "spl_card_number"

    init() {
        cardNumber = UserDefaults.standard.string(forKey: cardKey) ?? ""
    }

    func saveCardNumber() {
        UserDefaults.standard.set(cardNumber, forKey: cardKey)
    }

    func addBook(_ book: Book) {
        books.append(book)
    }

    func removeBooks(at offsets: IndexSet) {
        books.remove(atOffsets: offsets)
    }

    func clearBooks() {
        books.removeAll()
    }

    func placeAllHolds() async {
        guard !books.isEmpty else { return }
        isRunning = true
        holdResults = books.map { BookHoldResult(book: $0) }

        for index in holdResults.indices {
            holdResults[index].status = .searching
            do {
                let status = try await LibraryService.shared.searchAndPlaceHold(for: holdResults[index].book)
                holdResults[index].status = status
            } catch {
                holdResults[index].status = .failed(error.localizedDescription)
            }
            // Small delay to be respectful to the server
            try? await Task.sleep(nanoseconds: 500_000_000)
        }

        isRunning = false
    }
}
