import Foundation

enum LibraryError: Error, LocalizedError {
    case notAuthenticated
    case loginFailed
    case networkError(String)
    case bookNotFound
    case holdFailed(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Not logged in. Please log in first."
        case .loginFailed: return "Invalid library card number or PIN."
        case .networkError(let msg): return "Network error: \(msg)"
        case .bookNotFound: return "Book not found in the catalog."
        case .holdFailed(let msg): return "Could not place hold: \(msg)"
        }
    }
}

@MainActor
class LibraryService: ObservableObject {
    static let shared = LibraryService()

    @Published var isAuthenticated = false

    private let baseURL = "https://seattle.bibliocommons.com"
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.httpCookieAcceptPolicy = .always
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true
        self.session = URLSession(configuration: config)
    }

    // MARK: - Authentication

    func login(cardNumber: String, pin: String) async throws {
        // Step 1: GET login page to obtain CSRF token
        let loginPageURL = URL(string: "\(baseURL)/user/login")!
        var pageRequest = URLRequest(url: loginPageURL)
        pageRequest.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148", forHTTPHeaderField: "User-Agent")

        let (pageData, _) = try await session.data(for: pageRequest)
        guard let pageHTML = String(data: pageData, encoding: .utf8) else {
            throw LibraryError.networkError("Could not read login page")
        }

        let csrfToken = extractCSRFToken(from: pageHTML)

        // Step 2: POST credentials
        var loginRequest = URLRequest(url: URL(string: "\(baseURL)/user/login")!)
        loginRequest.httpMethod = "POST"
        loginRequest.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        loginRequest.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148", forHTTPHeaderField: "User-Agent")
        loginRequest.setValue("\(baseURL)", forHTTPHeaderField: "Referer")

        var params: [String: String] = [
            "utf8": "✓",
            "name": cardNumber,
            "user_pin": pin,
            "commit": "Log In"
        ]
        if let token = csrfToken {
            params["authenticity_token"] = token
        }
        loginRequest.httpBody = params.percentEncoded()

        let (_, loginResponse) = try await session.data(for: loginRequest)
        guard let httpResponse = loginResponse as? HTTPURLResponse else {
            throw LibraryError.networkError("Invalid response")
        }

        // BiblioCommons redirects to dashboard on success
        if httpResponse.statusCode == 200 || httpResponse.statusCode == 302 {
            // Verify we have a session cookie
            let cookies = HTTPCookieStorage.shared.cookies(for: URL(string: baseURL)!) ?? []
            let hasSession = cookies.contains { $0.name.contains("session") || $0.name.contains("_bc_") || $0.name.contains("user") }
            if hasSession || httpResponse.url?.path.contains("login") == false {
                isAuthenticated = true
                return
            }
        }
        throw LibraryError.loginFailed
    }

    func logout() {
        HTTPCookieStorage.shared.cookies(for: URL(string: baseURL)!)?.forEach {
            HTTPCookieStorage.shared.deleteCookie($0)
        }
        isAuthenticated = false
    }

    // MARK: - Search & Hold

    func searchAndPlaceHold(for book: Book) async throws -> HoldStatus {
        guard isAuthenticated else { throw LibraryError.notAuthenticated }

        // Search for the book
        let bibID = try await searchBook(book)
        guard let bibID else { return .notFound }

        // Place hold
        return try await placeHold(bibID: bibID)
    }

    private func searchBook(_ book: Book) async throws -> String? {
        var query = book.title
        if !book.author.isEmpty {
            query += " \(book.author)"
        }
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let searchURL = URL(string: "\(baseURL)/v2/search?query=\(encoded)&searchType=keyword&f_FORMAT=BK")!

        var request = URLRequest(url: searchURL)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, _) = try await session.data(for: request)

        // Try JSON API response first
        if let bibID = extractBibIDFromJSON(data) {
            return bibID
        }

        // Fall back to HTML parsing
        if let html = String(data: data, encoding: .utf8) {
            return extractBibIDFromHTML(html)
        }

        return nil
    }

    private func placeHold(bibID: String) async throws -> HoldStatus {
        // BiblioCommons hold placement endpoint
        let holdURL = URL(string: "\(baseURL)/holds")!
        var request = URLRequest(url: holdURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148", forHTTPHeaderField: "User-Agent")
        request.setValue("\(baseURL)", forHTTPHeaderField: "Referer")
        request.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")

        let params: [String: String] = [
            "bib_id": bibID,
            "format": "BK"
        ]
        request.httpBody = params.percentEncoded()

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw LibraryError.holdFailed("Invalid response")
        }

        let responseText = String(data: data, encoding: .utf8) ?? ""

        if httpResponse.statusCode == 200 || httpResponse.statusCode == 201 {
            if responseText.contains("already") || responseText.contains("duplicate") {
                return .alreadyOnHold
            }
            return .success
        } else if httpResponse.statusCode == 422 {
            if responseText.contains("already") {
                return .alreadyOnHold
            }
            throw LibraryError.holdFailed("HTTP \(httpResponse.statusCode)")
        } else {
            throw LibraryError.holdFailed("HTTP \(httpResponse.statusCode)")
        }
    }

    // MARK: - HTML/JSON Parsing Helpers

    private func extractCSRFToken(from html: String) -> String? {
        // Look for <meta name="csrf-token" content="...">
        let pattern = #"csrf-token["\s]+content=["\s]([^"]+)"#
        if let range = html.range(of: pattern, options: .regularExpression) {
            let match = String(html[range])
            if let contentRange = match.range(of: #"content="([^"]+)"#, options: .regularExpression) {
                let contentStr = String(match[contentRange])
                return contentStr
                    .replacingOccurrences(of: "content=\"", with: "")
                    .replacingOccurrences(of: "\"", with: "")
            }
        }
        // Also check input[name="authenticity_token"]
        if let tokenRange = html.range(of: #"authenticity_token[^>]+value="([^"]+)"#, options: .regularExpression) {
            let match = String(html[tokenRange])
            if let valRange = match.range(of: #"value="([^"]+)"#, options: .regularExpression) {
                return String(match[valRange])
                    .replacingOccurrences(of: "value=\"", with: "")
                    .replacingOccurrences(of: "\"", with: "")
            }
        }
        return nil
    }

    private func extractBibIDFromJSON(_ data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let entities = json["entities"] as? [String: Any],
              let bibs = entities["bibs"] as? [String: Any],
              let firstKey = bibs.keys.first else {
            return nil
        }
        return firstKey
    }

    private func extractBibIDFromHTML(_ html: String) -> String? {
        // Look for data-bib-id or /record/S30C{id} patterns
        let patterns = [
            #"data-bib-id="(\d+)"#,
            #"/record/S\d+C(\d+)"#,
            #"bib_id[=:]"?(\d+)"#
        ]
        for pattern in patterns {
            if let range = html.range(of: pattern, options: .regularExpression) {
                let match = String(html[range])
                // Extract digits from match
                let digits = match.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                if !digits.isEmpty { return digits }
            }
        }
        return nil
    }
}

// MARK: - Dictionary URL Encoding

private extension Dictionary where Key == String, Value == String {
    func percentEncoded() -> Data? {
        map { key, value in
            let escapedKey = key.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? key
            let escapedValue = value.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? value
            return "\(escapedKey)=\(escapedValue)"
        }
        .joined(separator: "&")
        .data(using: .utf8)
    }
}

private extension CharacterSet {
    static let urlQueryValueAllowed: CharacterSet = {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=+")
        return allowed
    }()
}
