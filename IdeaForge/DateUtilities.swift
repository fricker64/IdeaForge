import Foundation

/// Advances a date by a given number of days, optionally skipping weekends.
func advanceDate(from start: Date, by days: Int, skipWeekends: Bool) -> Date {
    let cal = Calendar.current
    var date = start
    var advanced = 0
    while advanced < days {
        date = cal.date(byAdding: .day, value: 1, to: date) ?? date
        if skipWeekends && cal.isDateInWeekend(date) { continue }
        advanced += 1
    }
    return date
}

/// Maps a DayEntry (1-indexed day number) to an actual calendar date.
func calendarDate(for entry: DayEntry, startDate: Date, skipWeekends: Bool) -> Date {
    advanceDate(from: startDate, by: entry.day - 1, skipWeekends: skipWeekends)
}
