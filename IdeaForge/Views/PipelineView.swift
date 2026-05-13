import SwiftUI
import SwiftData

struct PipelineView: View {
    @Environment(\.modelContext) private var context
    @Bindable var idea: Idea
    let provider: AIProvider
    var autoStart: Bool = false

    @State private var vm = PipelineViewModel()
    @State private var showResetConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let run = idea.pipeline {
                    pipelineTimeline(run: run)
                } else {
                    startCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Theme.cream.ignoresSafeArea())
        .onAppear {
            if autoStart, idea.pipeline == nil {
                Task { await vm.startPipeline(for: idea, provider: provider, context: context) }
            }
        }
        .confirmationDialog(
            "Reset pipeline?",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("Reset", role: .destructive) {
                vm.resetPipeline(for: idea, context: context)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will delete all stage outputs and choices. You'll need to re-run the pipeline, which uses API credits.")
        }
    }

    // MARK: - Start card

    private var startCard: some View {
        VStack(spacing: 14) {
            SectionHeader(title: "Idea Pipeline", systemImage: "arrow.triangle.branch")

            Text("Run your idea through a 4-stage AI pipeline: Clarifier → Scope Definer → Approach Selector → Task Orchestrator. At each stage you choose the direction; the AI writes the next prompt automatically.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            if let error = vm.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task {
                    await vm.startPipeline(for: idea, provider: provider, context: context)
                }
            } label: {
                Group {
                    if vm.isRunningStage {
                        ProgressView().tint(.white).frame(maxWidth: .infinity)
                    } else {
                        Label("Start Pipeline", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .buttonStyle(JadeButtonStyle())
            .disabled(vm.isRunningStage)
        }
        .card()
    }

    // MARK: - Pipeline timeline

    @ViewBuilder
    private func pipelineTimeline(run: PipelineRun) -> some View {
        // Error banner
        if let error = vm.errorMessage {
            Text(error)
                .font(.caption)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.red.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }

        // Stage cards
        ForEach(run.sortedStages) { stage in
            StageCard(
                stage: stage,
                isActive: stage.index == run.currentStageIndex,
                expandedPromptId: vm.expandedPromptStageId,
                expandedOutputId: vm.expandedOutputStageId,
                onTogglePrompt: { vm.togglePromptEditor(for: stage.id) },
                onToggleOutput: { vm.toggleOutputExpanded(for: stage.id) },
                onRun: {
                    Task {
                        await vm.runCurrentStage(run: run, provider: provider, context: context)
                    }
                },
                onRerun: {
                    Task {
                        await vm.rerunStage(stage, run: run, provider: provider, context: context)
                    }
                },
                onPickChoice: { choiceId in
                    Task {
                        await vm.pickChoice(
                            choiceId: choiceId,
                            stage: stage,
                            run: run,
                            idea: idea,
                            provider: provider,
                            context: context
                        )
                    }
                },
                isRunning: vm.isRunningStage
            )
        }

        // Save as Plan button — visible once task orchestrator completes
        if run.isComplete || run.sortedStages.last?.status == "complete" {
            savePlanCard(run: run)
        }

        // Reset button — confirmation required (costs API credits)
        Button {
            showResetConfirm = true
        } label: {
            Label("Reset Pipeline", systemImage: "arrow.counterclockwise")
                .font(.subheadline)
                .foregroundStyle(Theme.brownLight)
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    // MARK: - Save plan card

    private func savePlanCard(run: PipelineRun) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Pipeline Complete", systemImage: "checkmark.seal.fill")
            Text("All stages finished. Save the output as your idea's Plan.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button {
                vm.saveFinalPlan(run: run, idea: idea, context: context)
            } label: {
                Label("Save as Plan", systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(JadeButtonStyle())
        }
        .card()
    }
}
