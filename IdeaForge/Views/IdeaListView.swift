import SwiftUI
import SwiftData

struct IdeaListView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppState.self) private var appState
    @Query private var ideas: [Idea]
    @State private var viewModel = IdeasViewModel()
    @State private var ideaToDelete: Idea?
    @Query private var templates: [PromptTemplate]

    var defaultTemplate: PromptTemplate? {
        templates.first(where: { $0.isDefault }) ?? templates.first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                Group {
                    if ideas.isEmpty {
                        emptyState
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(viewModel.filteredIdeas(ideas)) { idea in
                                    NavigationLink {
                                        if let template = defaultTemplate {
                                            IdeaDetailView(idea: idea, template: template)
                                        }
                                    } label: {
                                        IdeaCardView(idea: idea) {
                                            viewModel.togglePriority(idea)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            ideaToDelete = idea
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        }
                    }
                }
            }
            .navigationTitle("Ideas")
            .searchable(text: $viewModel.searchText, prompt: "Search ideas")
            .navigationDestination(item: Binding(
                get: { appState.pipelineTarget },
                set: { appState.pipelineTarget = $0 }
            )) { idea in
                if let template = defaultTemplate {
                    IdeaDetailView(idea: idea, template: template, initialTab: 2,
                                   autoStartPipeline: true,
                                   pipelineProvider: appState.pipelineProvider)
                }
            }
            .confirmationDialog(
                "Delete this idea?",
                isPresented: Binding(get: { ideaToDelete != nil }, set: { if !$0 { ideaToDelete = nil } }),
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let idea = ideaToDelete {
                        viewModel.deleteIdea(idea, context: context)
                        ideaToDelete = nil
                    }
                }
                Button("Cancel", role: .cancel) { ideaToDelete = nil }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "lightbulb")
                .font(.system(size: 52))
                .foregroundStyle(Theme.jadeLight)
            Text("No Ideas Yet")
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
            Text("Tap Capture to jot down your first idea.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

struct IdeaCardView: View {
    let idea: Idea
    let onPriorityToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Priority indicator strip
            RoundedRectangle(cornerRadius: 2)
                .fill(idea.isPriority ? Theme.brown : Theme.border)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    Text(idea.title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        onPriorityToggle()
                    } label: {
                        Image(systemName: idea.isPriority ? "star.fill" : "star")
                            .foregroundStyle(idea.isPriority ? Theme.brown : Theme.brownLight)
                            .font(.subheadline)
                    }
                    .buttonStyle(.plain)
                }

                Text(idea.rawText)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    if idea.plan != nil {
                        Label("Plan ready", systemImage: "checkmark.circle.fill")
                            .font(.caption2.bold())
                            .foregroundStyle(Theme.jade)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Theme.jadeLight.opacity(0.35))
                            .clipShape(Capsule())
                    } else {
                        Label("No plan", systemImage: "clock")
                            .font(.caption2)
                            .foregroundStyle(Theme.brownLight)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Theme.brownLight.opacity(0.15))
                            .clipShape(Capsule())
                    }

                    Spacer()

                    Text(idea.updatedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary.opacity(0.6))
                }
            }
        }
        .card()
    }
}
