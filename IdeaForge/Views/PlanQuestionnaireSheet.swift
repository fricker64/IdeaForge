import SwiftUI

struct PlanQuestionnaireSheet: View {
    let idea: Idea
    let plan: IdeaPlan
    let provider: AIProvider
    let onComplete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var currentStep = 0
    @State private var targetDuration = 14
    @State private var consistency: ScheduleConsistency = .consistent
    @State private var dayAvailability: [Int: Double] = [:]
    @State private var freeformText = ""
    @State private var isRefining = false
    @State private var errorMessage: String?

    private let stepCount = 4
    private let durationOptions = [7, 14, 30, 60]

    private var canAdvance: Bool {
        if currentStep == 0 { return true }       // duration always has a default
        if currentStep == 1 { return true }       // consistency always has a default
        if currentStep == 2 { return true }       // freeform is optional
        return !isRefining                         // confirm step
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                StepFlowView(
                    stepCount: stepCount,
                    currentStep: $currentStep,
                    canAdvance: canAdvance,
                    onFinish: { Task { await refinePlan() } }
                ) {
                    ScrollView {
                        switch currentStep {
                        case 0: durationStep
                        case 1: scheduleStep
                        case 2: freeformStep
                        default: confirmStep
                        }
                    }
                }
            }
            .navigationTitle("Refine Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.brown)
                }
            }
        }
    }

    // MARK: - Duration

    private var durationStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How long do you want to work on this?")
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
                .padding(.top, 12)

            VStack(spacing: 8) {
                ForEach(durationOptions, id: \.self) { days in
                    Button {
                        targetDuration = days
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: targetDuration == days ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(targetDuration == days ? Theme.jade : Theme.border)
                                .font(.system(size: 18))
                            Text(durationLabel(days))
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(targetDuration == days ? Theme.jade.opacity(0.06) : Theme.cream)
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(targetDuration == days ? Theme.jade : Theme.border,
                                            lineWidth: targetDuration == days ? 1.5 : 1))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Schedule

    private var scheduleStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How busy is your schedule?")
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
                .padding(.top, 12)

            VStack(spacing: 8) {
                ForEach(ScheduleConsistency.allCases, id: \.self) { option in
                    Button {
                        consistency = option
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: consistency == option ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(consistency == option ? Theme.jade : Theme.border)
                                .font(.system(size: 18))
                            Text(option.rawValue)
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(consistency == option ? Theme.jade.opacity(0.06) : Theme.cream)
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(consistency == option ? Theme.jade : Theme.border,
                                            lineWidth: consistency == option ? 1.5 : 1))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if consistency == .inconsistent {
                Text("Set your availability for the next 7 days:")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 8)

                VStack(spacing: 6) {
                    ForEach(1...7, id: \.self) { day in
                        HStack {
                            Text("Day \(day)")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 50, alignment: .leading)
                            Slider(value: Binding(
                                get: { dayAvailability[day] ?? idea.hoursPerDay },
                                set: { dayAvailability[day] = $0 }
                            ), in: 0...8, step: 0.5)
                            .tint(Theme.jade)
                            Text(String(format: "%.1fh", dayAvailability[day] ?? idea.hoursPerDay))
                                .font(.caption.bold())
                                .foregroundStyle(Theme.jade)
                                .monospacedDigit()
                                .frame(width: 36)
                        }
                    }
                }
                .padding(12)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Freeform

    private var freeformStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Anything you'd change?")
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
                .padding(.top, 12)

            Text("Tell us what's not working or what you'd like adjusted. This is optional.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

            TextEditor(text: $freeformText)
                .font(.body)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 120)
                .padding(10)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Confirm

    private var confirmStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Ready to refine")
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
                .padding(.top, 12)

            VStack(alignment: .leading, spacing: 10) {
                summaryRow(label: "Duration", value: durationLabel(targetDuration))
                summaryRow(label: "Schedule", value: consistency.rawValue)
                summaryRow(label: "Hours/day", value: String(format: "%.1f", idea.hoursPerDay))
                if !freeformText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    summaryRow(label: "Notes", value: freeformText)
                }
            }
            .card()

            if let error = errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            if isRefining {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(Theme.jade)
                    Text("Refining plan...")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                }
                .padding(.top, 8)
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Helpers

    private func summaryRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(Theme.brown)
                .frame(width: 80, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
        }
    }

    private func durationLabel(_ days: Int) -> String {
        switch days {
        case 7:  return "1 week"
        case 14: return "2 weeks"
        case 30: return "1 month"
        case 60: return "2 months"
        default: return "\(days) days"
        }
    }

    private func refinePlan() async {
        isRefining = true
        errorMessage = nil

        let answers = QuestionnaireAnswers(
            targetDuration: targetDuration,
            scheduleConsistency: consistency,
            dailyAvailability: consistency == .inconsistent ? dayAvailability : nil,
            freeformFeedback: freeformText.isEmpty ? nil : freeformText
        )

        do {
            let result = try await PlanRefinementService.shared.refinePlan(
                plan: plan, idea: idea, answers: answers, provider: provider
            )
            plan.milestones = result.milestones
            plan.dailyPlanData = result.dailyPlanData
            plan.totalDays = result.totalDays
            plan.generatedAt = Date()
            try? context.save()
            isRefining = false
            onComplete()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            isRefining = false
        }
    }
}
