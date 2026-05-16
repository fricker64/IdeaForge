import SwiftUI

struct CalendarExportSheet: View {
    let idea: Idea
    let plan: IdeaPlan

    @Environment(\.dismiss) private var dismiss
    @State private var startDate = Date()
    @State private var skipWeekends = true
    @State private var isExporting = false
    @State private var resultMessage: String?
    @State private var hasError = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Start date picker
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Start Date", systemImage: "calendar")
                            DatePicker("Start", selection: $startDate, displayedComponents: .date)
                                .datePickerStyle(.graphical)
                                .tint(Theme.jade)
                        }
                        .card()

                        // Options
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Options", systemImage: "gearshape")
                            Toggle(isOn: $skipWeekends) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Skip weekends")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Tasks only scheduled on weekdays")
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .tint(Theme.jade)
                        }
                        .card()

                        // Preview
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Preview", systemImage: "eye")
                            let schedule = plan.schedule(for: idea.hoursPerDay)
                            let previewDays = Array(schedule.prefix(5))
                            let cal = Calendar.current
                            var previewDate = startDate

                            ForEach(Array(previewDays.enumerated()), id: \.element.id) { _, entry in
                                let displayDate = advanceDate(from: startDate, by: entry.day - 1, skipWeekends: skipWeekends)
                                HStack {
                                    Text(displayDate.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption.bold())
                                        .foregroundStyle(Theme.jade)
                                        .frame(width: 80, alignment: .leading)
                                    Text(entry.tasks.prefix(2).joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                        .lineLimit(1)
                                }
                            }

                            if schedule.count > 5 {
                                Text("+ \(schedule.count - 5) more days")
                                    .font(.caption)
                                    .foregroundStyle(Theme.brownLight)
                            }
                        }
                        .card()

                        // Result
                        if let msg = resultMessage {
                            Text(msg)
                                .font(.subheadline.bold())
                                .foregroundStyle(hasError ? .red : Theme.jade)
                                .multilineTextAlignment(.center)
                        }

                        // Export button
                        Button {
                            Task { await exportToCalendar() }
                        } label: {
                            Group {
                                if isExporting {
                                    ProgressView().tint(.white).frame(maxWidth: .infinity)
                                } else {
                                    Label("Export to Calendar", systemImage: "calendar.badge.plus")
                                        .frame(maxWidth: .infinity)
                                }
                            }
                        }
                        .buttonStyle(JadeButtonStyle())
                        .disabled(isExporting)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Add to Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.brown)
                }
            }
        }
    }

    private func advanceDate(from start: Date, by days: Int, skipWeekends: Bool) -> Date {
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

    private func exportToCalendar() async {
        isExporting = true
        hasError = false
        resultMessage = nil

        let granted = await CalendarService.shared.requestAccess()
        guard granted else {
            resultMessage = "Calendar access denied. Enable it in Settings > Privacy > Calendars."
            hasError = true
            isExporting = false
            return
        }

        // Save start date to plan
        plan.startDate = startDate

        do {
            let count = try CalendarService.shared.exportPlan(
                plan: plan,
                ideaTitle: idea.title,
                hoursPerDay: idea.hoursPerDay,
                startDate: startDate,
                skipWeekends: skipWeekends
            )
            resultMessage = "\(count) event\(count == 1 ? "" : "s") added to your calendar!"
            hasError = false
        } catch {
            resultMessage = "Failed to export: \(error.localizedDescription)"
            hasError = true
        }

        isExporting = false
    }
}
