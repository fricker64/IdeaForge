import EventKit
import Foundation

final class CalendarService {
    static let shared = CalendarService()
    private let store = EKEventStore()
    private static let calendarIDKey = "ideaForgeCalendarID"
    private static let calendarTitle = "IdeaForge"
    private init() {}

    // MARK: - Permission

    func requestAccess() async -> Bool {
        if #available(iOS 17.0, *) {
            return (try? await store.requestFullAccessToEvents()) ?? false
        } else {
            return await withCheckedContinuation { cont in
                store.requestAccess(to: .event) { granted, _ in
                    cont.resume(returning: granted)
                }
            }
        }
    }

    // MARK: - Dedicated calendar

    func findOrCreateIdeaForgeCalendar() -> EKCalendar {
        // Try cached ID first
        if let storedID = UserDefaults.standard.string(forKey: Self.calendarIDKey),
           let existing = store.calendar(withIdentifier: storedID) {
            return existing
        }

        // Search by title
        let calendars = store.calendars(for: .event)
        if let match = calendars.first(where: { $0.title == Self.calendarTitle }) {
            UserDefaults.standard.set(match.calendarIdentifier, forKey: Self.calendarIDKey)
            return match
        }

        // Create new
        let newCal = EKCalendar(for: .event, eventStore: store)
        newCal.title = Self.calendarTitle

        // Find a writable source (prefer iCloud, then local)
        let sources = store.sources
        let preferredSource = sources.first(where: { $0.sourceType == .calDAV })
            ?? sources.first(where: { $0.sourceType == .local })
            ?? sources.first

        if let source = preferredSource {
            newCal.source = source
        }

        do {
            try store.saveCalendar(newCal, commit: true)
            UserDefaults.standard.set(newCal.calendarIdentifier, forKey: Self.calendarIDKey)
        } catch {
            // Fallback: use default calendar
            if let def = store.defaultCalendarForNewEvents {
                return def
            }
        }

        return newCal
    }

    // MARK: - Export

    func exportPlan(
        plan: IdeaPlan,
        ideaTitle: String,
        hoursPerDay: Double,
        startDate: Date,
        skipWeekends: Bool
    ) throws -> [String] {
        let schedule = plan.schedule(for: hoursPerDay)
        guard !schedule.isEmpty else { return [] }

        let ideaForgeCalendar = findOrCreateIdeaForgeCalendar()
        let cal = Calendar.current
        var eventIDs: [String] = []

        for entry in schedule {
            let eventDate = advanceDate(from: startDate, by: entry.day - 1, skipWeekends: skipWeekends)

            let event = EKEvent(eventStore: store)
            event.title = "[\(ideaTitle)] Day \(entry.day)"
            event.notes = entry.tasks.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")

            var components = cal.dateComponents([.year, .month, .day], from: eventDate)
            components.hour = 9
            components.minute = 0
            let eventStart = cal.date(from: components) ?? eventDate
            let eventEnd = cal.date(byAdding: .hour, value: Int(ceil(hoursPerDay)), to: eventStart) ?? eventStart

            event.startDate = eventStart
            event.endDate = eventEnd
            event.calendar = ideaForgeCalendar

            try store.save(event, span: .thisEvent)
            eventIDs.append(event.eventIdentifier)
        }

        return eventIDs
    }

    // MARK: - Removal

    func removeEvents(identifiers: [String]) throws {
        for id in identifiers {
            if let event = store.event(withIdentifier: id) {
                try store.remove(event, span: .thisEvent)
            }
        }
    }
}
