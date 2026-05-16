import EventKit
import Foundation

final class CalendarService {
    static let shared = CalendarService()
    private let store = EKEventStore()
    private init() {}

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

    func exportPlan(
        plan: IdeaPlan,
        ideaTitle: String,
        hoursPerDay: Double,
        startDate: Date,
        skipWeekends: Bool
    ) throws -> Int {
        let schedule = plan.schedule(for: hoursPerDay)
        guard !schedule.isEmpty else { return 0 }

        let calendar = Calendar.current
        var eventCount = 0
        var currentDate = startDate

        for entry in schedule {
            // Advance to target day, skipping weekends if needed
            while skipWeekends && calendar.isDateInWeekend(currentDate) {
                currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? currentDate
            }

            let event = EKEvent(eventStore: store)
            event.title = "[\(ideaTitle)] Day \(entry.day)"
            event.notes = entry.tasks.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")

            // Set start/end time (default 9am start)
            var components = calendar.dateComponents([.year, .month, .day], from: currentDate)
            components.hour = 9
            components.minute = 0
            let eventStart = calendar.date(from: components) ?? currentDate
            let eventEnd = calendar.date(byAdding: .hour, value: Int(ceil(hoursPerDay)), to: eventStart) ?? eventStart

            event.startDate = eventStart
            event.endDate = eventEnd
            event.calendar = store.defaultCalendarForNewEvents

            try store.save(event, span: .thisEvent)
            eventCount += 1

            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? currentDate
        }

        return eventCount
    }
}
