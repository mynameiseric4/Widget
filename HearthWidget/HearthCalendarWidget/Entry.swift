import WidgetKit
import Foundation

/// The data snapshot fed to the widget view at a given point in time.
struct HearthWidgetEntry: TimelineEntry {
    /// The date this entry represents (required by TimelineEntry).
    let date: Date
    /// The next upcoming calendar event, or nil if none exists.
    let event: CalendarEvent?
    /// Whether the user has granted calendar access.
    let isAuthorized: Bool
}
