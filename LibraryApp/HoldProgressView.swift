import SwiftUI

struct HoldProgressView: View {
    @EnvironmentObject var appState: AppState

    private var completedCount: Int {
        appState.holdResults.filter { $0.status.isComplete }.count
    }

    private var successCount: Int {
        appState.holdResults.filter { $0.status.isSuccess }.count
    }

    var body: some View {
        NavigationStack {
            Group {
                if appState.holdResults.isEmpty {
                    placeHoldsPrompt
                } else {
                    resultsList
                }
            }
            .navigationTitle("Hold Queue")
            .toolbar {
                if !appState.holdResults.isEmpty && !appState.isRunning {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear") {
                            appState.holdResults.removeAll()
                        }
                    }
                }
            }
        }
    }

    private var placeHoldsPrompt: some View {
        ContentUnavailableView {
            Label("Ready to Place Holds", systemImage: "clock.badge.checkmark")
        } description: {
            Text("Add books on the Books tab, then tap the button below to place all holds at once.")
        } actions: {
            Button {
                Task { await appState.placeAllHolds() }
            } label: {
                Label("Place \(appState.books.count) Hold\(appState.books.count == 1 ? "" : "s")", systemImage: "arrow.up.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            .disabled(appState.books.isEmpty)
        }
    }

    private var resultsList: some View {
        VStack(spacing: 0) {
            if appState.isRunning {
                VStack(spacing: 8) {
                    ProgressView(value: Double(completedCount), total: Double(appState.holdResults.count))
                        .padding(.horizontal)
                    Text("\(completedCount) of \(appState.holdResults.count) processed")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 12)
                .background(.bar)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("\(successCount) holds placed successfully")
                        .font(.subheadline)
                    Spacer()
                }
                .padding()
                .background(.bar)
            }

            List(appState.holdResults) { result in
                HStack {
                    statusIcon(for: result.status)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(result.book.title)
                            .font(.body)
                        if !result.book.author.isEmpty {
                            Text(result.book.author)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(result.status.label)
                            .font(.caption2)
                            .foregroundStyle(statusColor(for: result.status))
                    }
                    Spacer()
                }
            }

            if !appState.isRunning {
                Button {
                    Task { await appState.placeAllHolds() }
                } label: {
                    Label("Run Again", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }
        }
    }

    @ViewBuilder
    private func statusIcon(for status: HoldStatus) -> some View {
        switch status {
        case .pending:
            Image(systemName: "clock")
                .foregroundStyle(.secondary)
        case .searching, .placing:
            ProgressView()
                .scaleEffect(0.7)
        case .success:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .notFound:
            Image(systemName: "questionmark.circle.fill")
                .foregroundStyle(.orange)
        case .alreadyOnHold:
            Image(systemName: "clock.badge.checkmark.fill")
                .foregroundStyle(.blue)
        case .failed:
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
        }
    }

    private func statusColor(for status: HoldStatus) -> Color {
        switch status {
        case .success: return .green
        case .notFound: return .orange
        case .alreadyOnHold: return .blue
        case .failed: return .red
        default: return .secondary
        }
    }
}
