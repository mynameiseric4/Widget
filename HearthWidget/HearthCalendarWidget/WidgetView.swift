import SwiftUI
import WidgetKit

// MARK: - Root View (routes to size-specific views)

struct HearthWidgetEntryView: View {
    let entry: HearthWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall:  SmallWidgetView(entry: entry)
        case .systemMedium: MediumWidgetView(entry: entry)
        case .systemLarge:  LargeWidgetView(entry: entry)
        default:            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Small Widget

struct SmallWidgetView: View {
    let entry: HearthWidgetEntry

    var body: some View {
        if !entry.isAuthorized {
            UnauthorizedView()
        } else if let event = entry.event {
            VStack(alignment: .leading, spacing: 4) {
                Label("Next Event", systemImage: "calendar")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(event.formattedDate)
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Text(event.title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .lineLimit(2)

                Text(event.formattedTimeRange)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(accentBackground(event))
        } else {
            NoEventView()
        }
    }

    private func accentBackground(_ event: CalendarEvent) -> some View {
        Color(
            red: event.calendarColor.red,
            green: event.calendarColor.green,
            blue: event.calendarColor.blue
        )
        .opacity(0.12)
    }
}

// MARK: - Medium Widget

struct MediumWidgetView: View {
    let entry: HearthWidgetEntry

    var body: some View {
        if !entry.isAuthorized {
            UnauthorizedView()
        } else if let event = entry.event {
            HStack(alignment: .center, spacing: 14) {
                // Colored accent bar
                RoundedRectangle(cornerRadius: 3)
                    .fill(accentColor(event))
                    .frame(width: 5)
                    .frame(maxHeight: .infinity)

                VStack(alignment: .leading, spacing: 6) {
                    Label("NEXT EVENT", systemImage: "calendar")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    Text(event.title)
                        .font(.title3)
                        .fontWeight(.semibold)
                        .lineLimit(1)

                    Text("\(event.formattedDate) · \(event.formattedTimeRange)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if let location = event.location, !location.isEmpty {
                        Label(location, systemImage: "mappin")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            NoEventView()
        }
    }

    private func accentColor(_ event: CalendarEvent) -> Color {
        Color(
            red: event.calendarColor.red,
            green: event.calendarColor.green,
            blue: event.calendarColor.blue
        )
    }
}

// MARK: - Large Widget

struct LargeWidgetView: View {
    let entry: HearthWidgetEntry

    var body: some View {
        if !entry.isAuthorized {
            UnauthorizedView()
        } else if let event = entry.event {
            VStack(alignment: .leading, spacing: 14) {
                // Header row
                HStack {
                    Label("NEXT EVENT", systemImage: "calendar")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("Updated \(entry.date, style: .relative) ago")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Divider()

                HStack(alignment: .top, spacing: 14) {
                    // Colored accent bar
                    RoundedRectangle(cornerRadius: 4)
                        .fill(accentColor(event))
                        .frame(width: 6)
                        .frame(height: 100)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(event.title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .lineLimit(2)

                        Label(event.formattedDate, systemImage: "calendar")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Label(event.formattedTimeRange, systemImage: "clock")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if let location = event.location, !location.isEmpty {
                            Label(location, systemImage: "mappin.and.ellipse")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }

                Spacer()

                Text("Tap to open Hearth")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            NoEventView()
        }
    }

    private func accentColor(_ event: CalendarEvent) -> Color {
        Color(
            red: event.calendarColor.red,
            green: event.calendarColor.green,
            blue: event.calendarColor.blue
        )
    }
}

// MARK: - Empty States

struct NoEventView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("No Upcoming Events")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct UnauthorizedView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text("Calendar Access Required")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Previews

#Preview(as: .systemSmall) {
    HearthCalendarWidget()
} timeline: {
    HearthWidgetEntry(
        date: .now,
        event: CalendarEvent(
            id: "1",
            title: "Design Review",
            startDate: Calendar.current.date(byAdding: .hour, value: 1, to: .now)!,
            endDate:   Calendar.current.date(byAdding: .hour, value: 2, to: .now)!,
            location: "Room 3B",
            isAllDay: false,
            calendarColor: CalendarColor(red: 0.20, green: 0.50, blue: 1.00)
        ),
        isAuthorized: true
    )
    HearthWidgetEntry(date: .now, event: nil, isAuthorized: true)
}
