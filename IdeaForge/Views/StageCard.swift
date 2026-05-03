import SwiftUI

// MARK: - StageCard

struct StageCard: View {
    let stage: PipelineStage
    let isActive: Bool
    let expandedPromptId: UUID?
    let expandedOutputId: UUID?
    let onTogglePrompt: () -> Void
    let onToggleOutput: () -> Void
    let onRun: () -> Void
    let onRerun: () -> Void
    let onPickChoice: (String) -> Void
    let isRunning: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            stageHeader

            // Body — depends on status
            switch stage.status {
            case "pending":
                pendingBody
            case "running":
                runningBody
            case "awaitingChoice":
                awaitingChoiceBody
            case "complete":
                completeBody
            default:
                EmptyView()
            }
        }
        .card()
    }

    // MARK: - Header

    private var stageHeader: some View {
        HStack(spacing: 10) {
            statusIcon
            VStack(alignment: .leading, spacing: 2) {
                Text(stage.stageTitle)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(statusLabel)
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            if stage.status == "complete" {
                Button(action: onRerun) {
                    Text("Re-run")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.brown)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule().stroke(Theme.brown, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 10)
    }

    private var statusIcon: some View {
        Group {
            switch stage.status {
            case "running":
                ProgressView()
                    .tint(Theme.jade)
                    .scaleEffect(0.8)
                    .frame(width: 22, height: 22)
            case "complete":
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.jade)
                    .font(.system(size: 20))
            case "awaitingChoice":
                Image(systemName: "arrow.triangle.branch")
                    .foregroundStyle(Theme.brown)
                    .font(.system(size: 18))
            default:
                Image(systemName: "circle")
                    .foregroundStyle(Theme.border)
                    .font(.system(size: 20))
            }
        }
    }

    private var statusLabel: String {
        switch stage.status {
        case "pending":    return "Waiting"
        case "running":    return "Thinking…"
        case "awaitingChoice": return "Choose a direction"
        case "complete":   return "Done"
        default:           return stage.status
        }
    }

    // MARK: - Pending body

    private var pendingBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            promptEditorToggle

            if expandedPromptId == stage.id {
                promptEditor
            }

            if isActive {
                Button(action: onRun) {
                    Label("Run Stage", systemImage: "play.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(JadeButtonStyle())
                .disabled(isRunning)
            }
        }
    }

    // MARK: - Running body

    private var runningBody: some View {
        HStack(spacing: 8) {
            ProgressView().tint(Theme.jade)
            Text("AI is working…")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.top, 4)
    }

    // MARK: - Awaiting choice body

    @ViewBuilder
    private var awaitingChoiceBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Output summary
            outputSummarySection

            Divider().overlay(Theme.border)

            Text("Choose a direction")
                .font(.caption.bold())
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.5)

            choiceButtons

            // Prompt editor toggle (still editable before choices lock in for next stage)
            promptEditorToggle
            if expandedPromptId == stage.id { promptEditor }
        }
    }

    // MARK: - Complete body

    @ViewBuilder
    private var completeBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onToggleOutput) {
                HStack {
                    Text(expandedOutputId == stage.id ? "Hide output" : "View output")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.jade)
                    Spacer()
                    Image(systemName: expandedOutputId == stage.id ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(Theme.jade)
                }
            }
            .buttonStyle(.plain)

            if expandedOutputId == stage.id {
                outputSummarySection
            }
        }
    }

    // MARK: - Reusable components

    private var promptEditorToggle: some View {
        Button(action: onTogglePrompt) {
            HStack {
                Image(systemName: "text.quote")
                    .font(.caption)
                Text(expandedPromptId == stage.id ? "Hide prompt" : "Edit prompt")
                    .font(.caption.bold())
                Spacer()
                Image(systemName: expandedPromptId == stage.id ? "chevron.up" : "chevron.down")
                    .font(.caption)
            }
            .foregroundStyle(Theme.brownLight)
        }
        .buttonStyle(.plain)
    }

    private var promptEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("System Prompt")
                .font(.caption2.bold())
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.5)

            // Read-only preview (stage.systemPrompt is @Model — editing via binding would need @Bindable)
            ScrollView {
                Text(stage.systemPrompt.isEmpty ? "No prompt set yet" : stage.systemPrompt)
                    .font(.caption)
                    .foregroundStyle(stage.systemPrompt.isEmpty ? Theme.textSecondary : Theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 120)
            .padding(10)
            .background(Theme.cream)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
        }
    }

    @ViewBuilder
    private var outputSummarySection: some View {
        if stage.rawOutput.isEmpty {
            Text("No output yet.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        } else {
            // Try to render a nice summary, fallback to raw JSON
            switch stage.stageType {
            case "clarifier":
                ClarifierOutputView(rawJSON: stage.rawOutput)
            case "scopeDefiner":
                ScopeOutputView(rawJSON: stage.rawOutput)
            case "approachSelector":
                ApproachOutputView(rawJSON: stage.rawOutput)
            case "taskOrchestrator":
                Text("Task plan generated. Use 'Save as Plan' to export.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            default:
                RawOutputView(rawJSON: stage.rawOutput)
            }
        }
    }

    @ViewBuilder
    private var choiceButtons: some View {
        switch stage.stageType {
        case "clarifier":
            if let response = try? JSONDecoder().decode(ClarifierResponse.self, from: stage.rawOutput.data(using: .utf8) ?? Data()) {
                VStack(spacing: 8) {
                    ForEach(response.directions) { direction in
                        ChoicePill(
                            id: direction.id,
                            title: "\(direction.id): \(direction.title)",
                            isSelected: stage.selectedChoiceId == direction.id,
                            action: { onPickChoice(direction.id) }
                        )
                    }
                }
            }
        case "scopeDefiner":
            if let response = try? JSONDecoder().decode(ScopeResponse.self, from: stage.rawOutput.data(using: .utf8) ?? Data()) {
                VStack(spacing: 8) {
                    ForEach(response.scopeVariants) { variant in
                        ChoicePill(
                            id: variant.id,
                            title: "\(variant.label): \(variant.description)",
                            isSelected: stage.selectedChoiceId == variant.id,
                            action: { onPickChoice(variant.id) }
                        )
                    }
                }
            }
        case "approachSelector":
            if let response = try? JSONDecoder().decode(ApproachResponse.self, from: stage.rawOutput.data(using: .utf8) ?? Data()) {
                VStack(spacing: 8) {
                    ForEach(response.approaches) { approach in
                        ChoicePill(
                            id: approach.id,
                            title: "\(approach.id): \(approach.title)",
                            isSelected: stage.selectedChoiceId == approach.id,
                            action: { onPickChoice(approach.id) }
                        )
                    }
                }
            }
        default:
            EmptyView()
        }
    }
}

// MARK: - Choice pill button

struct ChoicePill: View {
    let id: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold())
                .foregroundStyle(isSelected ? .white : Theme.brown)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? Theme.brown : Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Theme.brown, lineWidth: 1.5)
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Clarifier output renderer

struct ClarifierOutputView: View {
    let rawJSON: String

    private var response: ClarifierResponse? {
        guard let data = rawJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ClarifierResponse.self, from: data)
    }

    var body: some View {
        if let r = response {
            VStack(alignment: .leading, spacing: 10) {
                Label(r.summary, systemImage: "lightbulb.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.textPrimary)

                if !r.coreInsight.isEmpty {
                    Text("Core insight: \(r.coreInsight)")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                if !r.risks.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Risks")
                            .font(.caption2.bold())
                            .foregroundStyle(Theme.textSecondary)
                            .textCase(.uppercase)
                            .tracking(0.5)
                        ForEach(r.risks, id: \.self) { risk in
                            Label(risk, systemImage: "exclamationmark.triangle")
                                .font(.caption)
                                .foregroundStyle(Theme.brown)
                        }
                    }
                }

                ForEach(r.directions) { direction in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Option \(direction.id): \(direction.title)")
                            .font(.caption.bold())
                            .foregroundStyle(Theme.textPrimary)
                        Text(direction.description)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        } else {
            RawOutputView(rawJSON: rawJSON)
        }
    }
}

// MARK: - Scope output renderer

struct ScopeOutputView: View {
    let rawJSON: String

    private var response: ScopeResponse? {
        guard let data = rawJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ScopeResponse.self, from: data)
    }

    var body: some View {
        if let r = response {
            VStack(alignment: .leading, spacing: 10) {
                Text("Direction: \(r.chosenDirection)")
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.textPrimary)

                bulletList(title: "Core Features", items: r.coreFeatures, icon: "checkmark.circle")
                bulletList(title: "Nice to Have", items: r.niceToHave, icon: "plus.circle")
                bulletList(title: "Out of Scope", items: r.outOfScope, icon: "xmark.circle")
                bulletList(title: "Success Criteria", items: r.successCriteria, icon: "flag.fill")
            }
        } else {
            RawOutputView(rawJSON: rawJSON)
        }
    }

    private func bulletList(title: String, items: [String], icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.bold())
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.5)
            ForEach(items, id: \.self) { item in
                Label(item, systemImage: icon)
                    .font(.caption)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
    }
}

// MARK: - Approach output renderer

struct ApproachOutputView: View {
    let rawJSON: String

    private var response: ApproachResponse? {
        guard let data = rawJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ApproachResponse.self, from: data)
    }

    var body: some View {
        if let r = response {
            VStack(alignment: .leading, spacing: 10) {
                if !r.recommendation.isEmpty {
                    Label("Recommended: \(r.recommendation)", systemImage: "star.fill")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.brown)
                }
                ForEach(r.approaches) { approach in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(approach.id): \(approach.title)")
                            .font(.caption.bold())
                            .foregroundStyle(Theme.textPrimary)
                        Text(approach.description)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                        Text("Est. \(approach.estimatedHours)h · \(approach.techStack.joined(separator: ", "))")
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary.opacity(0.7))
                    }
                }
            }
        } else {
            RawOutputView(rawJSON: rawJSON)
        }
    }
}

// MARK: - Raw JSON fallback

struct RawOutputView: View {
    let rawJSON: String

    var body: some View {
        ScrollView(.horizontal) {
            Text(rawJSON)
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: 100)
        .padding(8)
        .background(Theme.cream)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
    }
}
