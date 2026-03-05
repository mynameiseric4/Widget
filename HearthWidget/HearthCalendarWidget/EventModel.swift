import Foundation

/// A calendar event model used by the widget to display event information.
struct CalendarEvent: Identifiable, Codable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let location: String?
    let isAllDay: Bool
    let calendarColor: CalendarColor

    /// A short time-range string, e.g. "9:00 AM – 10:00 AM" or "All Day".
    var formattedTimeRange: String {
        if isAllDay { return "All Day" }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "\(formatter.string(from: startDate)) – \(formatter.string(from: endDate))"
    }

    /// A human-friendly date label, e.g. "Today", "Tomorrow", or "Tue, Mar 10".
    var formattedDate: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(startDate) {
            return "Today"
        } else if calendar.isDateInTomorrow(startDate) {
            return "Tomorrow"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEE, MMM d"
            return formatter.string(from: startDate)
        }
    }
}

/// Codable representation of a calendar's accent color.
struct CalendarColor: Codable {
    let red: Double
    let green: Double
    let blue: Double
}
