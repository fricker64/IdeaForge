import SwiftUI
import SafariServices

struct PlanView: View {
    @Environment(\.modelContext) private var context
    @Bindable var idea: Idea
    let template: PromptTemplate
    let provider: AIProvider
    @State private var viewModel = IdeaDetailViewModel()
    @State private var expandedMilestones: Set<UUID> = []
    @State private var safariURL: URL?
    @State private var isEditingPlan = false
    @State private var editingMilestones: [Milestone] = []
    @State private var editingSchedule: [DayEntry] = []
    @State private var editMilestoneIndex: Int?
    @State private var editDayIndex: Int?
    @State private var showQuestionnaire = false
    @State private var showCalendarExport = false

    var plan: IdeaPlan? { idea.plan }

    var body: some View {
        Group {
            if let plan {
                ScrollView {
                    VStack(spacing: 16) {
                        statsCard(plan: plan)
                        sliderCard
                        scheduleSection(plan: plan)
                        milestonesSection(plan: plan)
                        if !isEditingPlan {
                            refineButton
                            regenerateButton
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                    .padding(.bottom, 20)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            if isEditingPlan {
                                // Save edits back to plan
                                plan.milestones = editingMilestones
                                plan.totalDays = Int(ceil(
                                    editingMilestones.map(\.hoursRequired).reduce(0, +) / max(idea.hoursPerDay, 0.5)
                                ))
                                plan.clearDailyPlanData()
                            } else {
                                // Enter edit mode
                                editingMilestones = plan.milestones
                                editingSchedule = plan.schedule(for: idea.hoursPerDay)
                            }
                            isEditingPlan.toggle()
                        } label: {
                            Text(isEditingPlan ? "Done" : "Edit")
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.jade)
                        }
                    }
                }
                .sheet(item: $editMilestoneIndex) { index in
                    if editingMilestones.indices.contains(index) {
                        EditMilestoneSheet(milestone: $editingMilestones[index])
                    }
                }
                .sheet(item: $editDayIndex) { index in
                    if editingSchedule.indices.contains(index) {
                        EditDaySheet(entry: $editingSchedule[index])
                    }
                }
            } else {
                emptyState
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream.ignoresSafeArea())
        .sheet(item: $safariURL) { url in SafariView(url: url) }
    }

    // MARK: - Stats

    private func statsCard(_ plan: IdeaPlan) -> some View {
        statsCard(plan: plan as IdeaPlan)
    }

    @AppStorage("velocityFactor") private var velocityFactor: Double = 1.0

    @ViewBuilder
    private func statsCard(plan: IdeaPlan) -> some View {
        let schedule = plan.schedule(for: idea.hoursPerDay)
        let rawHours = plan.milestones.map(\.hoursRequired).reduce(0, +)
        // Adjust for user's pace: slower users take longer, faster users take less
        let adjustedHours = velocityFactor > 0 ? rawHours / velocityFactor : rawHours
        let adjustedDays = schedule.count > 0
            ? Int(ceil(adjustedHours / max(idea.hoursPerDay, 0.5)))
            : plan.totalDays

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

    // MARK: - Slider

    private var sliderCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Hours per Day", systemImage: "slider.horizontal.3")
            HoursSlider(value: $idea.hoursPerDay)
        }
        .card()
    }

    // MARK: - Schedule

    @ViewBuilder
    private func scheduleSection(plan: IdeaPlan) -> some View {
        let days = isEditingPlan ? editingSchedule : plan.schedule(for: idea.hoursPerDay)
        let rawHours = (isEditingPlan ? editingMilestones : plan.milestones).map(\.hoursRequired).reduce(0, +)
        let adjustedHours = velocityFactor > 0 ? rawHours / velocityFactor : rawHours
        let totalDays = Int(ceil(adjustedHours / max(idea.hoursPerDay, 0.5)))
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Schedule — \(totalDays) days at \(Int(idea.hoursPerDay))h/day", systemImage: "calendar.badge.clock")
                Spacer()
                if !isEditingPlan {
                    Button {
                        showCalendarExport = true
                    } label: {
                        Image(systemName: "calendar.badge.plus")
                            .font(.subheadline)
                            .foregroundStyle(Theme.jade)
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $showCalendarExport) {
                        CalendarExportSheet(idea: idea, plan: plan)
                    }
                }
            }

            if days.isEmpty {
                Text("No schedule available for this hours setting.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                ForEach(Array(days.enumerated()), id: \.element.id) { index, entry in
                    if isEditingPlan {
                        DayCard(entry: entry)
                            .onTapGesture { editDayIndex = index }
                    } else {
                        DayCard(entry: entry)
                    }
                }
            }
        }
        .card()
    }

    // MARK: - Milestones

    @ViewBuilder
    private func milestonesSection(plan: IdeaPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Milestones", systemImage: "flag.checkered")
                Spacer()
                if isEditingPlan {
                    Button {
                        editingMilestones.append(Milestone(
                            title: "New Milestone",
                            description: "",
                            hoursRequired: 2.0,
                            resources: []
                        ))
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(Circle().fill(Theme.jade))
                    }
                    .buttonStyle(.plain)
                }
            }

            if isEditingPlan {
                ForEach(Array(editingMilestones.enumerated()), id: \.element.id) { index, milestone in
                    HStack(spacing: 10) {
                        // Drag hint
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(Theme.brownLight)
                            .font(.caption)

                        // Tap to edit
                        Button {
                            editMilestoneIndex = index
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(milestone.title)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.textPrimary)
                                Text(String(format: "%.0fh", milestone.hoursRequired))
                                    .font(.caption)
                                    .foregroundStyle(Theme.brownLight)
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        // Move up/down
                        if index > 0 {
                            Button {
                                editingMilestones.swapAt(index, index - 1)
                            } label: {
                                Image(systemName: "chevron.up")
                                    .font(.caption)
                                    .foregroundStyle(Theme.jade)
                            }
                            .buttonStyle(.plain)
                        }
                        if index < editingMilestones.count - 1 {
                            Button {
                                editingMilestones.swapAt(index, index + 1)
                            } label: {
                                Image(systemName: "chevron.down")
                                    .font(.caption)
                                    .foregroundStyle(Theme.jade)
                            }
                            .buttonStyle(.plain)
                        }

                        // Delete
                        Button {
                            editingMilestones.remove(at: index)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(Theme.brown)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Theme.brownLight.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Theme.brownLight.opacity(0.35), lineWidth: 1)
                    )
                }
            } else {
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
        }
        .card()
    }

    // MARK: - Refine

    private var refineButton: some View {
        Button {
            showQuestionnaire = true
        } label: {
            Label("Refine Plan", systemImage: "slider.horizontal.below.rectangle")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(JadeButtonStyle())
        .sheet(isPresented: $showQuestionnaire) {
            if let plan {
                PlanQuestionnaireSheet(
                    idea: idea,
                    plan: plan,
                    provider: provider,
                    onComplete: {}
                )
            }
        }
    }

    // MARK: - Regenerate

    private var regenerateButton: some View {
        VStack(spacing: 8) {
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Button {
                Task { await viewModel.regeneratePlan(for: idea, template: template, provider: provider, context: context) }
            } label: {
                Group {
                    if viewModel.isRegenerating {
                        ProgressView().tint(.white).frame(maxWidth: .infinity)
                    } else {
                        Label("Regenerate Plan", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .buttonStyle(JadeOutlineButtonStyle())
            .disabled(viewModel.isRegenerating)
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 52))
                .foregroundStyle(Theme.jadeLight)

            VStack(spacing: 6) {
                Text("No Plan Yet")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("Generate an AI plan when you're ready to spend the tokens.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                Task { await viewModel.regeneratePlan(for: idea, template: template, provider: provider, context: context) }
            } label: {
                Group {
                    if viewModel.isRegenerating {
                        ProgressView().tint(.white).frame(maxWidth: .infinity)
                    } else {
                        Label("Generate Plan with AI", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .buttonStyle(JadeButtonStyle())
            .disabled(viewModel.isRegenerating)
            .padding(.horizontal, 32)
        }
        .padding(32)
    }
}

// MARK: - Day Card

struct DayCard: View {
    let entry: DayEntry
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
            } label: {
                HStack {
                    Text("Day \(entry.day)")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.jade)
                    Spacer()
                    Text("\(entry.tasks.count) task\(entry.tasks.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Theme.brownLight)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Theme.jadeLight.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.jade.opacity(0.25), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(alignment: .leading, spacing: 6) {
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
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
    }
}

// MARK: - Milestone Card

struct MilestoneCard: View {
    let milestone: Milestone
    let isExpanded: Bool
    let onTap: () -> Void
    let onResourceTap: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            Button(action: onTap) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "flag.fill")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(7)
                        .background(Circle().fill(Theme.brown))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(milestone.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Text(String(format: "%.0f hours", milestone.hoursRequired))
                            .font(.caption)
                            .foregroundStyle(Theme.brownLight)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Theme.brownLight)
                        .padding(.top, 4)
                }
                .padding(12)
                .background(Theme.brownLight.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.brownLight.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    Text(milestone.description)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    if !milestone.resources.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Resources")
                                .font(.caption.bold())
                                .foregroundStyle(Theme.brown)
                                .tracking(0.8)

                            ForEach(milestone.resources) { resource in
                                Button {
                                    if let url = URL(string: resource.url) { onResourceTap(url) }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: iconFor(resource.type))
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                            .padding(5)
                                            .background(Circle().fill(Theme.jade))
                                        Text(resource.name)
                                            .font(.subheadline)
                                            .foregroundStyle(Theme.jade)
                                        Spacer()
                                        Image(systemName: "arrow.up.right")
                                            .font(.caption2)
                                            .foregroundStyle(Theme.jade.opacity(0.6))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(Theme.jadeLight.opacity(0.2))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Theme.jade.opacity(0.2), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(12)
            }
        }
    }

    private func iconFor(_ type: String) -> String {
        switch type.lowercased() {
        case "video":  return "play.fill"
        case "course": return "graduationcap.fill"
        case "docs":   return "doc.text.fill"
        default:       return "link"
        }
    }
}

// MARK: - Safari wrapper

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

extension Int: @retroactive Identifiable {
    public var id: Int { self }
}
