import Foundation

struct Book: Identifiable, Codable {
    let id: UUID
    var title: String
    var author: String

    init(id: UUID = UUID(), title: String, author: String = "") {
        self.id = id
        self.title = title
        self.author = author
    }
}

enum HoldStatus {
    case pending
    case searching
    case placing
    case success
    case notFound
    case alreadyOnHold
    case failed(String)

    var label: String {
        switch self {
        case .pending: return "Pending"
        case .searching: return "Searching..."
        case .placing: return "Placing hold..."
        case .success: return "Hold placed"
        case .notFound: return "Not found"
        case .alreadyOnHold: return "Already on hold"
        case .failed(let msg): return "Failed: \(msg)"
        }
    }

    var isComplete: Bool {
        switch self {
        case .success, .notFound, .alreadyOnHold, .failed: return true
        default: return false
        }
    }

    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}

struct BookHoldResult: Identifiable {
    let id: UUID
    let book: Book
    var status: HoldStatus

    init(book: Book) {
        self.id = book.id
        self.book = book
        self.status = .pending
    }
}
