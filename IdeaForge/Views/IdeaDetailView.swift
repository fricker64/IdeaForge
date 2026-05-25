import SwiftUI

struct IdeaDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var idea: Idea
    let template: PromptTemplate
    var initialTab: Int = 0
    var autoStartPipeline: Bool = false
    var pipelineProvider: AIProvider = .openAI
    @State private var provider: AIProvider = .openAI
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // Segmented picker — 3 new tabs
            Picker("", selection: $selectedTab) {
                Text("Engineer").tag(0)
                Text("View").tag(1)
                Image(systemName: "gearshape").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.cream)

            Divider().overlay(Theme.border)

            if selectedTab == 0 {
                IdeaEngineerTab(
                    idea: idea,
                    template: template,
                    provider: $provider,
                    autoStartPipeline: autoStartPipeline,
                    selectedTab: $selectedTab
                )
            } else if selectedTab == 1 {
                IdeaViewTab(idea: idea)
            } else {
                IdeaSettingsTab(idea: idea)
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
