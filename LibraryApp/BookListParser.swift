import Foundation

struct BookListParser {
    /// Parses a plain text or CSV file into Book entries.
    /// Supported formats:
    ///   - One title per line: "The Great Gatsby"
    ///   - Title, Author CSV: "The Great Gatsby, F. Scott Fitzgerald"
    static func parse(text: String) -> [Book] {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }

        return lines.compactMap { line in
            let parts = line.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            guard let title = parts.first, !title.isEmpty else { return nil }
            let author = parts.count > 1 ? parts[1] : ""
            return Book(title: title, author: author)
        }
    }

    static func parse(data: Data) -> [Book] {
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            return []
        }
        return parse(text: text)
    }
}
