import WidgetKit
import EventKit

/// Provides timeline entries by reading the next upcoming event from EventKit
/// (the system calendar database, which Hearth syncs its events into).
struct HearthWidgetProvider: TimelineProvider {

    // MARK: - TimelineProvider

    func placeholder(in context: Context) -> HearthWidgetEntry {
        HearthWidgetEntry(
            date: Date(),
            event: CalendarEvent(
                id: "preview",
                title: "Team Stand-up",
                startDate: Calendar.current.date(byAdding: .hour, value: 1, to: Date())!,
                endDate: Calendar.current.date(byAdding: .hour, value: 2, to: Date())!,
                location: "Conference Room A",
                isAllDay: false,
                calendarColor: CalendarColor(red: 0.20, green: 0.50, blue: 1.00)
            ),
            isAuthorized: true
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (HearthWidgetEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        fetchNextEvent(completion: completion)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HearthWidgetEntry>) -> Void) {
        fetchNextEvent { entry in
            let nextRefresh = Self.nextRefreshDate(for: entry)
            let timeline = Timeline(entries: [entry], policy: .after(nextRefresh))
            completion(timeline)
        }
    }

    // MARK: - Helpers

    /// Determine when the widget should next reload its timeline.
    ///
    /// Strategy:
    /// - If there's an upcoming event, refresh at its start time so the widget can
    ///   immediately update to the *next* event once the current one begins.
    /// - Otherwise, refresh every 30 minutes to catch newly-added events.
    /// - Never schedule a refresh in the past (minimum 5-minute window).
    private static func nextRefreshDate(for entry: HearthWidgetEntry) -> Date {
        let minimumRefresh = Date().addingTimeInterval(5 * 60)
        let defaultRefresh = Date().addingTimeInterval(30 * 60)

        guard let event = entry.event else { return defaultRefresh }

        // Refresh at event start so the widget moves to the next event.
        let atEventStart = event.startDate
        return max(atEventStart, minimumRefresh)
    }

    /// Request calendar access (if needed) then query for the soonest upcoming event.
    private func fetchNextEvent(completion: @escaping (HearthWidgetEntry) -> Void) {
        let store = EKEventStore()
        let status = EKEventStore.authorizationStatus(for: .event)

        switch status {
        case .authorized, .fullAccess:
            let event = queryNextEvent(using: store)
            completion(HearthWidgetEntry(date: Date(), event: event, isAuthorized: true))

        case .notDetermined:
            store.requestFullAccessToEvents { granted, _ in
                if granted {
                    let event = self.queryNextEvent(using: store)
                    completion(HearthWidgetEntry(date: Date(), event: event, isAuthorized: true))
                } else {
                    completion(HearthWidgetEntry(date: Date(), event: nil, isAuthorized: false))
                }
            }

        default:
            completion(HearthWidgetEntry(date: Date(), event: nil, isAuthorized: false))
        }
    }

    /// Fetch the earliest event starting from now within the next 7 days.
    private func queryNextEvent(using store: EKEventStore) -> CalendarEvent? {
        let now = Date()
        let futureLimit = Calendar.current.date(byAdding: .day, value: 7, to: now)!

        let predicate = store.predicateForEvents(withStart: now, end: futureLimit, calendars: nil)
        let sorted = store.events(matching: predicate).sorted { $0.startDate < $1.startDate }

        guard let ekEvent = sorted.first else { return nil }

        let color = calendarColor(from: ekEvent)

        return CalendarEvent(
            id: ekEvent.eventIdentifier ?? UUID().uuidString,
            title: ekEvent.title ?? "Untitled Event",
            startDate: ekEvent.startDate,
            endDate: ekEvent.endDate,
            location: ekEvent.location,
            isAllDay: ekEvent.isAllDay,
            calendarColor: color
        )
    }

    /// Extract the CGColor components from an EKCalendar and return a CalendarColor.
    private func calendarColor(from event: EKEvent) -> CalendarColor {
        let components = event.calendar.cgColor?.components ?? []
        return CalendarColor(
            red:   Double(components[safe: 0] ?? 0.20),
            green: Double(components[safe: 1] ?? 0.50),
            blue:  Double(components[safe: 2] ?? 1.00)
        )
    }
}

// MARK: - Safe Array Subscript

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
