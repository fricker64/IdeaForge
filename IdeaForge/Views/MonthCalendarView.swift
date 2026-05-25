import SwiftUI

struct MonthCalendarView: View {
    let plan: IdeaPlan
    let hoursPerDay: Double
    let skipWeekends: Bool
    @Binding var selectedDate: Date?

    @State private var displayMonth = Date()

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    private let weekdays = ["S", "M", "T", "W", "T", "F", "S"]
    private let cal = Calendar.current

    var body: some View {
        VStack(spacing: 12) {
            // Month/year header with nav arrows
            HStack {
                Button {
                    withAnimation { shiftMonth(-1) }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.jade)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(displayMonth.formatted(.dateTime.month(.wide).year()))
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)

                Spacer()

                Button {
                    withAnimation { shiftMonth(1) }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.jade)
                }
                .buttonStyle(.plain)
            }

            // Weekday headers
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.caption2.bold())
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Day cells
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(dayCells(), id: \.id) { cell in
                    if let date = cell.date {
                        dayView(date: date, hasTask: cell.hasTask)
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    selectedDate = date
                                }
                            }
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }
        }
        .onAppear {
            if let start = plan.startDate {
                displayMonth = start
            }
        }
    }

    // MARK: - Day cell view

    private func dayView(date: Date, hasTask: Bool) -> some View {
        let isToday = cal.isDateInToday(date)
        let isSelected = selectedDate.map { cal.isDate($0, inSameDayAs: date) } ?? false
        let isCurrentMonth = cal.isDate(date, equalTo: displayMonth, toGranularity: .month)

        return Text("\(cal.component(.day, from: date))")
            .font(.subheadline)
            .fontWeight(isToday ? .bold : .regular)
            .foregroundStyle(
                isSelected ? .white :
                !isCurrentMonth ? Theme.textSecondary.opacity(0.3) :
                hasTask ? Theme.textPrimary :
                Theme.textSecondary
            )
            .frame(width: 36, height: 36)
            .background {
                if isSelected {
                    Circle().fill(Theme.jade)
                } else if hasTask {
                    Circle().fill(Theme.jadeLight.opacity(0.4))
                }
            }
            .overlay {
                if isToday && !isSelected {
                    Circle().stroke(Theme.jade, lineWidth: 2)
                }
            }
    }

    // MARK: - Grid data

    private struct DayCell: Identifiable {
        let id: Int
        let date: Date?
        let hasTask: Bool
    }

    private func dayCells() -> [DayCell] {
        guard let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: displayMonth)),
              let range = cal.range(of: .day, in: .month, for: monthStart) else {
            return []
        }

        let taskDates = buildTaskDateSet()
        let firstWeekday = cal.component(.weekday, from: monthStart) // 1=Sun
        var cells: [DayCell] = []

        // Leading empty cells
        for i in 0..<(firstWeekday - 1) {
            cells.append(DayCell(id: -i - 1, date: nil, hasTask: false))
        }

        // Day cells
        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: monthStart) {
                let dateKey = cal.startOfDay(for: date)
                cells.append(DayCell(id: day * 100, date: date, hasTask: taskDates.contains(dateKey)))
            }
        }

        return cells
    }

    /// Maps DayEntry days → actual calendar dates, returns set of matching dates.
    private func buildTaskDateSet() -> Set<Date> {
        guard let startDate = plan.startDate else { return [] }
        let schedule = plan.schedule(for: hoursPerDay)
        var dates = Set<Date>()
        for entry in schedule {
            let date = advanceDate(from: startDate, by: entry.day - 1, skipWeekends: skipWeekends)
            dates.insert(cal.startOfDay(for: date))
        }
        return dates
    }

    private func shiftMonth(_ delta: Int) {
        if let next = cal.date(byAdding: .month, value: delta, to: displayMonth) {
            displayMonth = next
        }
    }
}
