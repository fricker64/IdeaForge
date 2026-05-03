import SwiftUI
import SwiftData

struct CaptureView: View {
    @Environment(\.modelContext) private var context
    @Query private var templates: [PromptTemplate]
    @Query private var ideas: [Idea]

    @State private var viewModel = CaptureViewModel()
    @State private var selectedTemplate: PromptTemplate?
    @State private var selectedIdea: Idea?
    @State private var provider: AIProvider = .openAI
    @State private var showIdeaPicker = false

    var defaultTemplate: PromptTemplate? {
        templates.first(where: { $0.isDefault }) ?? templates.first
    }

    var isEmpty: Bool {
        viewModel.ideaText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        textInputCard
                        recordSection
                        if !ideas.isEmpty { attachCard }
                        providerCard
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }
                        actionButtons
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Capture")
            .task { await viewModel.requestPermissions() }
            .sheet(isPresented: $showIdeaPicker) {
                IdeaPickerSheet(ideas: ideas, selected: $selectedIdea)
            }
        }
    }

    // MARK: - Text input

    private var textInputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Your Idea", systemImage: "lightbulb")
            ZStack(alignment: .topLeading) {
                TextEditor(text: $viewModel.ideaText)
                    .frame(minHeight: 140)
                    .scrollContentBackground(.hidden)
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Done") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                            }
                            .foregroundStyle(Theme.jade)
                            .fontWeight(.semibold)
                        }
                    }
                if viewModel.ideaText.isEmpty {
                    Text("What's on your mind?")
                        .font(.body)
                        .foregroundStyle(Theme.textSecondary.opacity(0.5))
                        .padding(.top, 8)
                        .padding(.leading, 4)
                        .allowsHitTesting(false)
                }
            }
        }
        .card()
    }

    // MARK: - Record button

    private var recordSection: some View {
        VStack(spacing: 8) {
            SectionHeader(
                title: viewModel.isRecording ? "Recording…" : viewModel.isTranscribing ? "Transcribing…" : "Tap to Record",
                systemImage: "mic"
            )
            HStack {
                Spacer()
                RecordButton(
                    isRecording: viewModel.isRecording,
                    isTranscribing: viewModel.isTranscribing,
                    onTap: {
                        if viewModel.isRecording {
                            Task { await viewModel.stopAndTranscribe() }
                        } else {
                            viewModel.startRecording()
                        }
                    },
                    averagePower: viewModel.averagePower
                )
                Spacer()
            }
        }
        .card()
    }

    // MARK: - Attach to idea

    private var attachCard: some View {
        Button { showIdeaPicker = true } label: {
            HStack {
                Image(systemName: "paperclip")
                    .foregroundStyle(Theme.brown)
                Text(selectedIdea?.title ?? "Attach to existing idea (optional)")
                    .foregroundStyle(selectedIdea != nil ? Theme.textPrimary : Theme.textSecondary)
                    .font(.subheadline)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Theme.brownLight)
            }
        }
        .buttonStyle(.plain)
        .card()
    }

    // MARK: - Provider picker

    private var providerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "AI Provider", systemImage: "cpu")
            Picker("AI Provider", selection: $provider) {
                ForEach(AIProvider.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
        }
        .card()
    }

    // MARK: - Action buttons

    private var actionButtons: some View {
        VStack(spacing: 10) {
            // Save without AI
            Button {
                viewModel.saveIdea(context: context, existingIdea: selectedIdea)
                selectedIdea = nil
            } label: {
                Label("Save Idea", systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(JadeOutlineButtonStyle())
            .disabled(isEmpty)

            // Generate plan immediately
            Button {
                guard let template = selectedTemplate ?? defaultTemplate else { return }
                Task {
                    await viewModel.generatePlan(
                        template: template,
                        provider: provider,
                        context: context,
                        existingIdea: selectedIdea
                    )
                    selectedIdea = nil
                }
            } label: {
                Group {
                    if viewModel.isGenerating {
                        ProgressView().tint(.white).frame(maxWidth: .infinity)
                    } else {
                        Label("Generate Plan Now", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .buttonStyle(JadeButtonStyle())
            .disabled(viewModel.isGenerating || isEmpty)
        }
    }
}

// MARK: - Idea picker sheet

struct IdeaPickerSheet: View {
    let ideas: [Idea]
    @Binding var selected: Idea?
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    var filtered: [Idea] {
        guard !search.isEmpty else { return ideas }
        return ideas.filter { $0.title.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()
                List {
                    Button("None — start fresh") {
                        selected = nil
                        dismiss()
                    }
                    .foregroundStyle(Theme.textSecondary)

                    ForEach(filtered) { idea in
                        Button(idea.title) {
                            selected = idea
                            dismiss()
                        }
                        .foregroundStyle(Theme.textPrimary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .searchable(text: $search)
            .navigationTitle("Attach to Idea")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.brown)
                }
            }
        }
    }
}
