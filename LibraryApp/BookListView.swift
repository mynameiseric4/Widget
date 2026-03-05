import SwiftUI
import UniformTypeIdentifiers

struct BookListView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingFilePicker = false
    @State private var showingAddBook = false
    @State private var newTitle = ""
    @State private var newAuthor = ""

    var body: some View {
        NavigationStack {
            Group {
                if appState.books.isEmpty {
                    ContentUnavailableView {
                        Label("No Books", systemImage: "books.vertical")
                    } description: {
                        Text("Import a list or add books manually.")
                    } actions: {
                        Button("Import File") { showingFilePicker = true }
                            .buttonStyle(.borderedProminent)
                        Button("Add Book") { showingAddBook = true }
                            .buttonStyle(.bordered)
                    }
                } else {
                    List {
                        ForEach(appState.books) { book in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(book.title)
                                    .font(.body)
                                if !book.author.isEmpty {
                                    Text(book.author)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete(perform: appState.removeBooks)
                    }
                }
            }
            .navigationTitle("Books (\(appState.books.count))")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !appState.books.isEmpty {
                        EditButton()
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showingFilePicker = true
                    } label: {
                        Image(systemName: "doc.badge.plus")
                    }
                    Button {
                        showingAddBook = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [.plainText, .commaSeparatedText, UTType(filenameExtension: "csv") ?? .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleFileImport(result)
            }
            .sheet(isPresented: $showingAddBook) {
                addBookSheet
            }
        }
    }

    private var addBookSheet: some View {
        NavigationStack {
            Form {
                Section("Book Details") {
                    TextField("Title", text: $newTitle)
                    TextField("Author (optional)", text: $newAuthor)
                }
            }
            .navigationTitle("Add Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingAddBook = false
                        newTitle = ""
                        newAuthor = ""
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        guard !newTitle.isEmpty else { return }
                        appState.addBook(Book(title: newTitle, author: newAuthor))
                        newTitle = ""
                        newAuthor = ""
                        showingAddBook = false
                    }
                    .disabled(newTitle.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        if let data = try? Data(contentsOf: url) {
            let parsed = BookListParser.parse(data: data)
            for book in parsed {
                appState.addBook(book)
            }
        }
    }
}
