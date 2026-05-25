import SwiftUI

struct IdeaEngineerTab: View {
    @Environment(\.modelContext) private var context
    @Bindable var idea: Idea
    let template: PromptTemplate
    @Binding var provider: AIProvider
    var autoStartPipeline: Bool = false
    @Binding var selectedTab: Int

    @State private var viewModel = IdeaDetailViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Provider picker
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "AI Provider", systemImage: "cpu")
                    Picker("Provider", selection: $provider) {
                        ForEach(AIProvider.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                .card()

                // Pipeline section — always available
                PipelineView(idea: idea, provider: provider, autoStart: autoStartPipeline)
                    .background(Color.clear)

                // Plan generation / refinement (when plan exists or can be generated)
                if idea.plan != nil {
                    planActionsCard
                } else if idea.pipeline == nil {
                    generatePlanCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Theme.cream.ignoresSafeArea())
    }

    // MARK: - Generate plan directly (no pipeline)

    private var generatePlanCard: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Quick Generate", systemImage: "sparkles")
            Text("Skip the pipeline and generate a plan directly from your idea.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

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

    // MARK: - Plan actions (refine / regenerate)

    @State private var showQuestionnaire = false

    private var planActionsCard: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Plan Actions", systemImage: "doc.badge.gearshape")

            Button {
                showQuestionnaire = true
            } label: {
                Label("Refine Plan", systemImage: "slider.horizontal.below.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(JadeButtonStyle())
            .sheet(isPresented: $showQuestionnaire) {
                if let plan = idea.plan {
                    PlanQuestionnaireSheet(
                        idea: idea,
                        plan: plan,
                        provider: provider,
                        onComplete: { selectedTab = 1 }
                    )
                }
            }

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
                }
            } label: {
                Group {
                    if viewModel.isRegenerating {
                        ProgressView().tint(Theme.jade).frame(maxWidth: .infinity)
                    } else {
                        Label("Regenerate Plan", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .buttonStyle(JadeOutlineButtonStyle())
            .disabled(viewModel.isRegenerating)
        }
        .card()
    }
}
