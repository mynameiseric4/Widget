import WidgetKit
import SwiftUI

/// The main widget configuration.
///
/// - Tapping the widget opens the Hearth app via its URL scheme.
///   Replace `hearth://open` with the actual URL scheme registered in the Hearth app's Info.plist
///   (e.g., `hearth://`, `hearthapp://`, etc.).
///
/// - Data is read from the system Calendar via EventKit, so no App Group is required.
///   Hearth must sync its events to the system Calendar for them to appear here.
struct HearthCalendarWidget: Widget {
    let kind: String = "HearthCalendarWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HearthWidgetProvider()) { entry in
            HearthWidgetEntryView(entry: entry)
                // Opens Hearth when the user taps the widget.
                // TODO: Replace "hearth" with the actual URL scheme of the Hearth app.
                .widgetURL(URL(string: "hearth://open"))
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Hearth Calendar")
        .description("Shows your next upcoming event from Hearth.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
