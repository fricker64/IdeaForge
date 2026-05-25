import SwiftUI
import SafariServices

struct IdeaViewTab: View {
    @Bindable var idea: Idea
    @State private var mode: ViewMode = .timeline
    @State private var selectedDate: Date?
    @State private var expandedMilestones: Set<UUID> = []
    @State private var safariURL: URL?
    @State private var skipWeekends = true
    @AppStorage("velocityFactor") private var velocityFactor: Double = 1.0

    enum ViewMode: String, CaseIterable {
        case timeline = "Timeline"
        case tasks = "Tasks"
    }

    var body: some View {
        Group {
            if let plan = idea.plan {
                ScrollView {
                    VStack(spacing: 16) {
                        // Mode toggle
                        Picker("View Mode", selection: $mode) {
                            ForEach(ViewMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)

                        if mode == .timeline {
                            timelineContent(plan: plan)
                        } else {
                            tasksContent(plan: plan)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 20)
                }
            } else {
                emptyState
            }
        }
        .background(Theme.cream.ignoresSafeArea())
        .sheet(item: $safariURL) { url in SafariView(url: url) }
    }

    // MARK: - Timeline mode

    @ViewBuilder
    private func timelineContent(plan: IdeaPlan) -> some View {
        // Today's tasks card
        if let startDate = plan.startDate {
            todayCard(plan: plan, startDate: startDate)
        }

        // Calendar grid
        if plan.startDate != nil {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Calendar", systemImage: "calendar")
                MonthCalendarView(
                    plan: plan,
                    hoursPerDay: idea.hoursPerDay,
                    skipWeekends: skipWeekends,
                    selectedDate: $selectedDate
                )
            }
            .card()
        } else {
            startDatePrompt(plan: plan)
        }

        // Selected day detail
        if let date = selectedDate, let plan = idea.plan {
            selectedDayDetail(plan: plan, date: date)
        }
    }

    // MARK: - Today card

    @ViewBuilder
    private func todayCard(plan: IdeaPlan, startDate: Date) -> some View {
        let schedule = plan.schedule(for: idea.hoursPerDay)
        let today = Calendar.current.startOfDay(for: Date())

        let todayEntry = schedule.first { entry in
            let entryDate = Calendar.current.startOfDay(
                for: advanceDate(from: startDate, by: entry.day - 1, skipWeekends: skipWeekends)
            )
            return entryDate == today
        }

        if let entry = todayEntry {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Today — Day \(entry.day)", systemImage: "sun.max")
                ForEach(entry.tasks, id: \.self) { task in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(Theme.jade)
                            .frame(width: 6, height: 6)
                            .padding(.top, 5)
                        Text(task)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
            .card()
        }
    }

    // MARK: - Start date prompt

    private func startDatePrompt(plan: IdeaPlan) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Set Start Date", systemImage: "calendar.badge.plus")
            Text("Pick a start date to see your plan on the calendar.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            DatePicker("Start", selection: Binding(
                get: { plan.startDate ?? Date() },
                set: { plan.startDate = $0 }
            ), displayedComponents: .date)
            .datePickerStyle(.graphical)
            .tint(Theme.jade)
        }
        .card()
    }

    // MARK: - Selected day detail

    @ViewBuilder
    private func selectedDayDetail(plan: IdeaPlan, date: Date) -> some View {
        if let startDate = plan.startDate {
            let schedule = plan.schedule(for: idea.hoursPerDay)
            let entry = schedule.first { e in
                let entryDate = Calendar.current.startOfDay(
                    for: advanceDate(from: startDate, by: e.day - 1, skipWeekends: skipWeekends)
                )
                return entryDate == Calendar.current.startOfDay(for: date)
            }

            if let entry {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(
                        title: "Day \(entry.day) — \(date.formatted(date: .abbreviated, time: .omitted))",
                        systemImage: "list.bullet"
                    )
                    ForEach(entry.tasks, id: \.self) { task in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(Theme.jade)
                                .frame(width: 6, height: 6)
                                .padding(.top, 5)
                            Text(task)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }
                }
                .card()
            } else {
                VStack(spacing: 8) {
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text("No tasks scheduled")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .card()
            }
        }
    }

    // MARK: - Tasks mode

    @ViewBuilder
    private func tasksContent(plan: IdeaPlan) -> some View {
        // Stats
        statsCard(plan: plan)

        // Milestones
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Milestones", systemImage: "flag.checkered")

            ForEach(plan.milestones) { milestone in
                MilestoneCard(
                    milestone: milestone,
                    isExpanded: expandedMilestones.contains(milestone.id),
                    onTap: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if expandedMilestones.contains(milestone.id) {
                                expandedMilestones.remove(milestone.id)
                            } else {
                                expandedMilestones.insert(milestone.id)
                            }
                        }
                    },
                    onResourceTap: { url in safariURL = url }
                )
            }
        }
        .card()
    }

    // MARK: - Stats

    @ViewBuilder
    private func statsCard(plan: IdeaPlan) -> some View {
        let rawHours = plan.milestones.map(\.hoursRequired).reduce(0, +)
        let adjustedHours = velocityFactor > 0 ? rawHours / velocityFactor : rawHours
        let adjustedDays = Int(ceil(adjustedHours / max(idea.hoursPerDay, 0.5)))

        HStack(spacing: 0) {
            statCell(value: "\(adjustedDays)", label: "Days", icon: "calendar")
            Divider().frame(height: 40).background(Theme.border)
            statCell(value: "\(plan.milestones.count)", label: "Milestones", icon: "flag")
            Divider().frame(height: 40).background(Theme.border)
            statCell(value: String(format: "%.0fh", adjustedHours), label: "Total", icon: "clock")
        }
        .card()
    }

    private func statCell(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(Theme.jade)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 52))
                .foregroundStyle(Theme.jadeLight)

            VStack(spacing: 6) {
                Text("No Plan Yet")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("Head to Idea Engineer to create a plan.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(32)
    }
}
