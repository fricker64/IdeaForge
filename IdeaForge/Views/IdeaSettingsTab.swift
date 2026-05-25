import SwiftUI

struct IdeaSettingsTab: View {
    @Environment(\.modelContext) private var context
    @Bindable var idea: Idea

    @State private var isEditingIdea = false
    @State private var editTitle = ""
    @State private var editRawText = ""
    @State private var showAddNote = false
    @State private var newNoteText = ""
    @State private var showCalendarExport = false
    @State private var isRemovingEvents = false
    @State private var removalMessage: String?

    // Plan editing
    @State private var isEditingPlan = false
    @State private var editingMilestones: [Milestone] = []
    @State private var editMilestoneIndex: Int?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ideaTextCard
                notesCard
                hoursCard
                priorityCard

                if let plan = idea.plan {
                    startDateCard(plan: plan)
                    planEditCard(plan: plan)
                    calendarCard(plan: plan)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Theme.cream.ignoresSafeArea())
        .sheet(isPresented: $showAddNote) {
            AddNoteSheet(text: $newNoteText) {
                let note = IdeaNote(text: newNoteText.trimmingCharacters(in: .whitespacesAndNewlines))
                idea.notes.append(note)
                idea.updatedAt = Date()
                newNoteText = ""
                showAddNote = false
            }
        }
        .sheet(item: $editMilestoneIndex) { index in
            if editingMilestones.indices.contains(index) {
                EditMilestoneSheet(milestone: $editingMilestones[index])
            }
        }
    }

    // MARK: - Idea text

    private var ideaTextCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeader(title: "Idea", systemImage: "lightbulb")
                Spacer()
                Button {
                    if isEditingIdea {
                        let trimmed = editTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        idea.title = trimmed.isEmpty ? String(editRawText.prefix(60)) : trimmed
                        idea.rawText = editRawText
                        idea.updatedAt = Date()
                    } else {
                        editTitle = idea.title
                        editRawText = idea.rawText
                    }
                    isEditingIdea.toggle()
                } label: {
                    Image(systemName: isEditingIdea ? "checkmark.circle.fill" : "pencil")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.jade)
                }
                .buttonStyle(.plain)
            }

            if isEditingIdea {
                TextField("Title", text: $editTitle)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(10)
                    .background(Theme.cream)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))

                TextEditor(text: $editRawText)
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120)
                    .padding(8)
                    .background(Theme.cream)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
            } else {
                Text(idea.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(idea.rawText)
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .card()
    }

    // MARK: - Notes

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "Notes", systemImage: "note.text")
                Spacer()
                Button {
                    showAddNote = true
                } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(Circle().fill(Theme.jade))
                }
                .buttonStyle(.plain)
            }

            if idea.notes.isEmpty {
                Text("No notes yet. Tap + to add one.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                ForEach(idea.notes.sorted(by: { $0.createdAt < $1.createdAt })) { note in
                    NoteCard(note: note)
                        .contextMenu {
                            Button(role: .destructive) {
                                context.delete(note)
                                idea.updatedAt = Date()
                            } label: {
                                Label("Delete Note", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .card()
    }

    // MARK: - Hours per day

    private var hoursCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Hours per Day", systemImage: "slider.horizontal.3")
            HoursSlider(value: $idea.hoursPerDay)
        }
        .card()
    }

    // MARK: - Priority

    private var priorityCard: some View {
        HStack {
            SectionHeader(title: "Priority", systemImage: "star")
            Spacer()
            Toggle("", isOn: $idea.isPriority)
                .tint(Theme.jade)
                .labelsHidden()
                .onChange(of: idea.isPriority) { _, newValue in
                    if newValue {
                        NotificationService.shared.schedulePriorityReminder(for: idea)
                    } else {
                        NotificationService.shared.cancelPriorityReminder(for: idea)
                    }
                }
        }
        .card()
    }

    // MARK: - Start date

    private func startDateCard(plan: IdeaPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Start Date", systemImage: "calendar")
            DatePicker("Start", selection: Binding(
                get: { plan.startDate ?? Date() },
                set: { plan.startDate = $0 }
            ), displayedComponents: .date)
            .tint(Theme.jade)
        }
        .card()
    }

    // MARK: - Plan editing

    @ViewBuilder
    private func planEditCard(plan: IdeaPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Milestones", systemImage: "flag.checkered")
                Spacer()
                Button {
                    if isEditingPlan {
                        plan.milestones = editingMilestones
                        plan.totalDays = Int(ceil(
                            editingMilestones.map(\.hoursRequired).reduce(0, +) / max(idea.hoursPerDay, 0.5)
                        ))
                        plan.clearDailyPlanData()
                    } else {
                        editingMilestones = plan.milestones
                    }
                    isEditingPlan.toggle()
                } label: {
                    Text(isEditingPlan ? "Done" : "Edit")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.jade)
                }
                .buttonStyle(.plain)
            }

            if isEditingPlan {
                // Add button
                Button {
                    editingMilestones.append(Milestone(
                        title: "New Milestone",
                        description: "",
                        hoursRequired: 2.0,
                        resources: []
                    ))
                } label: {
                    Label("Add Milestone", systemImage: "plus")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.jade)
                }
                .buttonStyle(.plain)

                ForEach(Array(editingMilestones.enumerated()), id: \.element.id) { index, milestone in
                    HStack(spacing: 10) {
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(Theme.brownLight)
                            .font(.caption)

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
                    HStack(spacing: 10) {
                        Image(systemName: "flag.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.brown)
                        Text(milestone.title)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text(String(format: "%.0fh", milestone.hoursRequired))
                            .font(.caption)
                            .foregroundStyle(Theme.brownLight)
                    }
                }
            }
        }
        .card()
    }

    // MARK: - Calendar export / removal

    @ViewBuilder
    private func calendarCard(plan: IdeaPlan) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Calendar", systemImage: "calendar.badge.plus")

            Button {
                showCalendarExport = true
            } label: {
                Label("Export to Calendar", systemImage: "calendar.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(JadeButtonStyle())
            .sheet(isPresented: $showCalendarExport) {
                CalendarExportSheet(idea: idea, plan: plan)
            }

            if !plan.calendarEventIDs.isEmpty {
                if let msg = removalMessage {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                Button {
                    Task { await removeCalendarEvents(plan: plan) }
                } label: {
                    Group {
                        if isRemovingEvents {
                            ProgressView().tint(Theme.brown).frame(maxWidth: .infinity)
                        } else {
                            Label("Remove from Calendar", systemImage: "calendar.badge.minus")
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .buttonStyle(JadeOutlineButtonStyle())
                .disabled(isRemovingEvents)
            }
        }
        .card()
    }

    private func removeCalendarEvents(plan: IdeaPlan) async {
        isRemovingEvents = true
        removalMessage = nil

        let granted = await CalendarService.shared.requestAccess()
        guard granted else {
            removalMessage = "Calendar access denied."
            isRemovingEvents = false
            return
        }

        do {
            try CalendarService.shared.removeEvents(identifiers: plan.calendarEventIDs)
            let count = plan.calendarEventIDs.count
            plan.calendarEventIDs = []
            removalMessage = "Removed \(count) event\(count == 1 ? "" : "s") from calendar."
        } catch {
            removalMessage = "Failed: \(error.localizedDescription)"
        }

        isRemovingEvents = false
    }
}
