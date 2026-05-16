import SwiftUI

struct SpeedTestView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep = 0
    @State private var selections: [String: Double] = [:]

    private let categories = SpeedProfile.categories
    // stepCount = 1 (intro) + categories.count + 1 (summary)
    private var stepCount: Int { 1 + categories.count + 1 }

    private var canAdvance: Bool {
        if currentStep == 0 { return true }
        if currentStep <= categories.count {
            return selections[categories[currentStep - 1]] != nil
        }
        return true // summary step
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                StepFlowView(
                    stepCount: stepCount,
                    currentStep: $currentStep,
                    canAdvance: canAdvance,
                    onFinish: {
                        let profile = SpeedProfile(speeds: selections)
                        profile.save()
                        // Also update the global velocity factor to the average
                        UserDefaults.standard.set(profile.averageFactor, forKey: "velocityFactor")
                        dismiss()
                    }
                ) {
                    ScrollView {
                        if currentStep == 0 {
                            introStep
                        } else if currentStep <= categories.count {
                            categoryStep(for: categories[currentStep - 1])
                        } else {
                            summaryStep
                        }
                    }
                }
            }
            .navigationTitle("Speed Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.brown)
                }
            }
        }
    }

    // MARK: - Intro

    private var introStep: some View {
        VStack(spacing: 20) {
            Image(systemName: "gauge.with.dots.needle.67percent")
                .font(.system(size: 48))
                .foregroundStyle(Theme.jade)
                .padding(.top, 20)

            Text("Calibrate Your Speed")
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("Answer a few quick questions about how fast you work on different types of tasks. This helps IdeaForge create more accurate time estimates in your plans.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Text("Takes about 90 seconds")
                .font(.caption)
                .foregroundStyle(Theme.brownLight)
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Category step

    private func categoryStep(for category: String) -> some View {
        let info = categoryInfo(category)
        let selected = selections[category]

        return VStack(alignment: .leading, spacing: 16) {
            // Category header
            HStack(spacing: 10) {
                Image(systemName: info.icon)
                    .font(.title3)
                    .foregroundStyle(Theme.jade)
                Text(info.title)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
            }
            .padding(.top, 12)

            Text(info.scenario)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

            Text("How long would this take you?")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.textPrimary)

            // Options
            VStack(spacing: 8) {
                ForEach(info.options, id: \.factor) { option in
                    Button {
                        selections[category] = option.factor
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: selected == option.factor ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selected == option.factor ? Theme.jade : Theme.border)
                                .font(.system(size: 18))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.label)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.textPrimary)
                                Text(option.detail)
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(selected == option.factor ? Theme.jade.opacity(0.06) : Theme.cream)
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(selected == option.factor ? Theme.jade : Theme.border,
                                            lineWidth: selected == option.factor ? 1.5 : 1))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Summary

    private var summaryStep: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundStyle(Theme.jade)
                .padding(.top, 20)

            Text("Your Speed Profile")
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            VStack(spacing: 8) {
                ForEach(categories, id: \.self) { category in
                    if let factor = selections[category] {
                        HStack {
                            Image(systemName: categoryInfo(category).icon)
                                .foregroundStyle(Theme.jade)
                                .frame(width: 24)
                            Text(categoryInfo(category).title)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text(speedLabel(factor))
                                .font(.subheadline.bold())
                                .foregroundStyle(factorColor(factor))
                        }
                        .padding(12)
                        .background(Theme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .card()

            let avg = SpeedProfile(speeds: selections).averageFactor
            Text("Overall: \(speedLabel(avg))")
                .font(.headline)
                .foregroundStyle(Theme.jade)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Helpers

    private func speedLabel(_ factor: Double) -> String {
        switch factor {
        case ..<0.6:  return "Careful"
        case ..<0.9:  return "Steady"
        case ..<1.15: return "Average"
        case ..<1.5:  return "Quick"
        default:      return "Fast"
        }
    }

    private func factorColor(_ factor: Double) -> Color {
        switch factor {
        case ..<0.6:  return Theme.brown
        case ..<0.9:  return Theme.brownLight
        case ..<1.15: return Theme.textSecondary
        case ..<1.5:  return Theme.jadeMid
        default:      return Theme.jade
        }
    }

    private struct SpeedOption {
        let label: String
        let detail: String
        let factor: Double
    }

    private struct CategoryInfo {
        let title: String
        let icon: String
        let scenario: String
        let options: [SpeedOption]
    }

    private func categoryInfo(_ category: String) -> CategoryInfo {
        switch category {
        case "coding":
            return CategoryInfo(
                title: "Coding",
                icon: "chevron.left.forwardslash.chevron.right",
                scenario: "You're asked to build a simple login form with email/password validation and error handling.",
                options: [
                    SpeedOption(label: "A full day or more", detail: "I'd need to look up a lot and take my time", factor: 0.5),
                    SpeedOption(label: "Half a day", detail: "Doable but I'd need to reference docs", factor: 0.75),
                    SpeedOption(label: "A couple hours", detail: "Standard stuff for me", factor: 1.0),
                    SpeedOption(label: "Under an hour", detail: "I've done this many times", factor: 1.5),
                    SpeedOption(label: "30 minutes or less", detail: "I could do this in my sleep", factor: 2.0),
                ]
            )
        case "design":
            return CategoryInfo(
                title: "Design",
                icon: "paintbrush",
                scenario: "You need to design a clean settings page with grouped sections, toggles, and a color theme picker.",
                options: [
                    SpeedOption(label: "A full day or more", detail: "Design isn't really my thing", factor: 0.5),
                    SpeedOption(label: "Half a day", detail: "I can manage but it takes me a while", factor: 0.75),
                    SpeedOption(label: "A couple hours", detail: "I have a decent eye for this", factor: 1.0),
                    SpeedOption(label: "Under an hour", detail: "I have strong design instincts", factor: 1.5),
                    SpeedOption(label: "30 minutes or less", detail: "I'm a design pro", factor: 2.0),
                ]
            )
        case "writing":
            return CategoryInfo(
                title: "Writing",
                icon: "text.alignleft",
                scenario: "You need to write a clear 1-page project brief explaining a new feature to your team.",
                options: [
                    SpeedOption(label: "A few hours", detail: "Writing takes me a while to get right", factor: 0.5),
                    SpeedOption(label: "About an hour", detail: "I need time to organize my thoughts", factor: 0.75),
                    SpeedOption(label: "30-45 minutes", detail: "I can structure my thoughts quickly", factor: 1.0),
                    SpeedOption(label: "15-20 minutes", detail: "Words come easily to me", factor: 1.5),
                    SpeedOption(label: "Under 15 minutes", detail: "I write fast and clearly", factor: 2.0),
                ]
            )
        case "research":
            return CategoryInfo(
                title: "Research",
                icon: "magnifyingglass",
                scenario: "You need to compare 3 different libraries/frameworks and recommend one for your project.",
                options: [
                    SpeedOption(label: "Most of a day", detail: "I like to be very thorough", factor: 0.5),
                    SpeedOption(label: "A few hours", detail: "I need time to read and compare", factor: 0.75),
                    SpeedOption(label: "1-2 hours", detail: "I'm efficient at finding what matters", factor: 1.0),
                    SpeedOption(label: "Under an hour", detail: "I know where to look and what to compare", factor: 1.5),
                    SpeedOption(label: "30 minutes", detail: "I've got strong instincts and a process", factor: 2.0),
                ]
            )
        default: // planning
            return CategoryInfo(
                title: "Planning",
                icon: "list.bullet.clipboard",
                scenario: "You need to break down a medium-sized feature into milestones with time estimates and dependencies.",
                options: [
                    SpeedOption(label: "Half a day or more", detail: "I struggle to estimate and prioritise", factor: 0.5),
                    SpeedOption(label: "A couple hours", detail: "I can plan but need time to think it through", factor: 0.75),
                    SpeedOption(label: "About an hour", detail: "I'm decent at scoping work", factor: 1.0),
                    SpeedOption(label: "Under 30 minutes", detail: "Planning is a strength of mine", factor: 1.5),
                    SpeedOption(label: "15 minutes", detail: "I can decompose tasks in my head quickly", factor: 2.0),
                ]
            )
        }
    }
}
