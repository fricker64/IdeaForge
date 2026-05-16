import SwiftUI

struct IdeaDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var idea: Idea
    let template: PromptTemplate
    var initialTab: Int = 0
    var autoStartPipeline: Bool = false
    var pipelineProvider: AIProvider = .openAI
    @State private var viewModel = IdeaDetailViewModel()
    @State private var showAddNote = false
    @State private var provider: AIProvider = .openAI
    @State private var selectedTab = 0
    @State private var isEditingIdea = false
    @State private var editTitle = ""
    @State private var editRawText = ""

    var body: some View {
        VStack(spacing: 0) {
            // Segmented picker replaces nested TabView — avoids double tab bar
            Picker("", selection: $selectedTab) {
                Text("Idea").tag(0)
                Text("Plan").tag(1)
                Text("Pipeline").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.cream)

            Divider().overlay(Theme.border)

            if selectedTab == 0 {
                ideaTab
            } else if selectedTab == 1 {
                PlanView(idea: idea, template: template, provider: provider)
            } else {
                PipelineView(idea: idea, provider: provider, autoStart: autoStartPipeline)
            }
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(idea.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if initialTab != 0 { selectedTab = initialTab }
            if autoStartPipeline { provider = pipelineProvider }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    idea.isPriority.toggle()
                    if idea.isPriority {
                        NotificationService.shared.schedulePriorityReminder(for: idea)
                    } else {
                        NotificationService.shared.cancelPriorityReminder(for: idea)
                    }
                } label: {
                    Image(systemName: idea.isPriority ? "star.fill" : "star")
                        .foregroundStyle(idea.isPriority ? Theme.brown : Theme.brownLight)
                }
            }
        }
        .sheet(isPresented: $showAddNote) {
            AddNoteSheet(text: $viewModel.newNoteText) {
                viewModel.addNote(to: idea, context: context)
                showAddNote = false
            }
        }
    }

    // MARK: - Idea tab

    private var ideaTab: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Raw idea text card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        SectionHeader(title: "Idea", systemImage: "lightbulb")
                        Spacer()
                        Button {
                            if isEditingIdea {
                                // Save edits
                                let trimmed = editTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                idea.title = trimmed.isEmpty ? String(editRawText.prefix(60)) : trimmed
                                idea.rawText = editRawText
                                idea.updatedAt = Date()
                            } else {
                                // Enter edit mode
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
                        Text(idea.rawText)
                            .font(.body)
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
                .card()

                // Generate plan card (only when no plan exists)
                if idea.plan == nil {
                    VStack(spacing: 12) {
                        SectionHeader(title: "Generate Plan", systemImage: "sparkles")

                        Picker("Provider", selection: $provider) {
                            ForEach(AIProvider.allCases, id: \.self) { Text($0.rawValue) }
                        }
                        .pickerStyle(.segmented)

                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }

                        Button {
                            Task {
                                await viewModel.regeneratePlan(
                                    for: idea,
                                    template: template,
                                    provider: provider,
                                    context: context
                                )
                                // Auto-switch to plan tab once generated
                                if idea.plan != nil { selectedTab = 1 }
                            }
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
                    }
                    .card()
                }

                // Notes section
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
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Theme.cream.ignoresSafeArea())
    }
}

// MARK: - Note card

struct NoteCard: View {
    let note: IdeaNote

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(note.text)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
            Text(note.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary.opacity(0.6))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cream)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Theme.border, lineWidth: 1)
        )
    }
}

// MARK: - Add Note Sheet

struct AddNoteSheet: View {
    @Binding var text: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()
                TextEditor(text: $text)
                    .focused($focused)
                    .padding()
                    .scrollContentBackground(.hidden)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                    .padding()
            }
            .navigationTitle("Add Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.brown)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave() }
                        .foregroundStyle(Theme.jade)
                        .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium])
    }
}
