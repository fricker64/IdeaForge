import SwiftUI

// MARK: - StageCard

struct StageCard: View {
    @Bindable var stage: PipelineStage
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
        VStack(alignment: .leading, spacing: 12) {
            stageHeader

            switch stage.status {
            case "pending":   pendingBody
            case "running":   runningBody
            case "awaitingChoice": awaitingChoiceBody
            case "complete":  completeBody
            default:          EmptyView()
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
                        .background(Capsule().stroke(Theme.brown, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var statusIcon: some View {
        Group {
            switch stage.status {
            case "running":
                ProgressView().tint(Theme.jade).scaleEffect(0.8).frame(width: 22, height: 22)
            case "complete":
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.jade).font(.system(size: 20))
            case "awaitingChoice":
                Image(systemName: "arrow.triangle.branch").foregroundStyle(Theme.brown).font(.system(size: 18))
            default:
                Image(systemName: "circle").foregroundStyle(Theme.border).font(.system(size: 20))
            }
        }
    }

    private var statusLabel: String {
        switch stage.status {
        case "pending":        return "Waiting"
        case "running":        return "Thinking…"
        case "awaitingChoice": return "Pick a direction below"
        case "complete":       return "Done"
        default:               return stage.status
        }
    }

    // MARK: - Pending

    private var pendingBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            promptEditorSection
            if isActive {
                Button(action: onRun) {
                    Group {
                        if isRunning {
                            ProgressView().tint(.white).frame(maxWidth: .infinity)
                        } else {
                            Label("Run Stage", systemImage: "play.fill").frame(maxWidth: .infinity)
                        }
                    }
                }
                .buttonStyle(JadeButtonStyle())
                .disabled(isRunning)
            }
        }
    }

    // MARK: - Running

    private var runningBody: some View {
        HStack(spacing: 8) {
            ProgressView().tint(Theme.jade)
            Text("AI is working…").font(.subheadline).foregroundStyle(Theme.textSecondary)
        }
    }

    // MARK: - Awaiting choice

    @ViewBuilder
    private var awaitingChoiceBody: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Summary / insight strip
            summaryStrip

            Divider().overlay(Theme.border)

            // Direction/variant/approach cards — output + choice in one
            choiceCards

            // Prompt editor
            promptEditorSection
        }
    }

    // MARK: - Complete

    @ViewBuilder
    private var completeBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onToggleOutput) {
                HStack {
                    Text(expandedOutputId == stage.id ? "Hide output" : "View output")
                        .font(.caption.bold()).foregroundStyle(Theme.jade)
                    Spacer()
                    Image(systemName: expandedOutputId == stage.id ? "chevron.up" : "chevron.down")
                        .font(.caption).foregroundStyle(Theme.jade)
                }
            }
            .buttonStyle(.plain)

            if expandedOutputId == stage.id {
                completedOutputView
            }
        }
    }

    // MARK: - Summary strip (for awaitingChoice)

    @ViewBuilder
    private var summaryStrip: some View {
        switch stage.stageType {
        case "clarifier":
            if let r = decodedClarifier {
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.summary)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text(r.coreInsight)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    if !r.risks.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption2).foregroundStyle(Theme.brown)
                            Text(r.risks.joined(separator: " · "))
                                .font(.caption2).foregroundStyle(Theme.brown)
                        }
                    }
                }
            }
        case "scopeDefiner":
            if let r = decodedScope {
                Text("Chosen direction: \(r.chosenDirection)")
                    .font(.subheadline.bold()).foregroundStyle(Theme.textPrimary)
            }
        case "approachSelector":
            if let r = decodedApproach, !r.recommendation.isEmpty {
                Label("AI recommends: \(r.recommendation)", systemImage: "star.fill")
                    .font(.caption.bold()).foregroundStyle(Theme.brown)
            }
        default:
            EmptyView()
        }
    }

    // MARK: - Choice cards

    @ViewBuilder
    private var choiceCards: some View {
        switch stage.stageType {
        case "clarifier":
            if let r = decodedClarifier {
                VStack(spacing: 10) {
                    ForEach(r.directions) { dir in
                        DirectionCard(
                            id: dir.id,
                            title: dir.title,
                            description: dir.description,
                            pros: dir.pros,
                            cons: dir.cons,
                            isSelected: stage.selectedChoiceId == dir.id,
                            onPick: { onPickChoice(dir.id) }
                        )
                    }
                }
            } else {
                jsonParseError
            }

        case "scopeDefiner":
            if let r = decodedScope {
                // Show feature lists
                VStack(alignment: .leading, spacing: 8) {
                    bulletGroup(title: "Core Features", items: r.coreFeatures, icon: "checkmark.circle.fill", color: Theme.jade)
                    bulletGroup(title: "Nice to Have", items: r.niceToHave, icon: "plus.circle", color: Theme.textSecondary)
                    bulletGroup(title: "Out of Scope", items: r.outOfScope, icon: "xmark.circle", color: .red.opacity(0.7))
                    bulletGroup(title: "Success Criteria", items: r.successCriteria, icon: "flag.fill", color: Theme.brown)
                }
                .padding(.bottom, 4)

                Divider().overlay(Theme.border)
                Text("Choose a scope")
                    .font(.caption2.bold()).foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase).tracking(0.5)

                VStack(spacing: 10) {
                    ForEach(r.scopeVariants) { v in
                        SimpleChoiceCard(
                            id: v.id,
                            label: v.label,
                            description: v.description,
                            isSelected: stage.selectedChoiceId == v.id,
                            onPick: { onPickChoice(v.id) }
                        )
                    }
                }
            } else {
                jsonParseError
            }

        case "approachSelector":
            if let r = decodedApproach {
                VStack(spacing: 10) {
                    ForEach(r.approaches) { approach in
                        ApproachCard(
                            approach: approach,
                            isSelected: stage.selectedChoiceId == approach.id,
                            onPick: { onPickChoice(approach.id) }
                        )
                    }
                }
            } else {
                jsonParseError
            }

        case "taskOrchestrator":
            Label("Task plan ready. Scroll down to save as Plan.", systemImage: "checkmark.seal")
                .font(.subheadline).foregroundStyle(Theme.jade)

        default:
            EmptyView()
        }
    }

    // MARK: - Complete output (collapsed/expanded)

    @ViewBuilder
    private var completedOutputView: some View {
        switch stage.stageType {
        case "clarifier":
            if let r = decodedClarifier {
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.summary).font(.caption.bold()).foregroundStyle(Theme.textPrimary)
                    if let chosen = stage.selectedChoiceId,
                       let dir = r.directions.first(where: { $0.id == chosen }) {
                        Label("Chose: \(dir.title)", systemImage: "checkmark.circle.fill")
                            .font(.caption).foregroundStyle(Theme.jade)
                    }
                }
            }
        case "scopeDefiner":
            if let r = decodedScope, let chosen = stage.selectedChoiceId,
               let v = r.scopeVariants.first(where: { $0.id == chosen }) {
                Label("Scope: \(v.label) — \(v.description)", systemImage: "checkmark.circle.fill")
                    .font(.caption).foregroundStyle(Theme.jade)
            }
        case "approachSelector":
            if let r = decodedApproach, let chosen = stage.selectedChoiceId,
               let a = r.approaches.first(where: { $0.id == chosen }) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Chose: \(a.title)", systemImage: "checkmark.circle.fill")
                        .font(.caption.bold()).foregroundStyle(Theme.jade)
                    Text(a.techStack.joined(separator: ", "))
                        .font(.caption2).foregroundStyle(Theme.textSecondary)
                }
            }
        case "taskOrchestrator":
            Label("Task plan generated", systemImage: "checkmark.seal.fill")
                .font(.caption).foregroundStyle(Theme.jade)
        default:
            EmptyView()
        }
    }

    // MARK: - Prompt editor

    private var promptEditorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: onTogglePrompt) {
                HStack {
                    Image(systemName: "text.quote").font(.caption)
                    Text(expandedPromptId == stage.id ? "Hide prompt" : "Edit prompt")
                        .font(.caption.bold())
                    Spacer()
                    Image(systemName: expandedPromptId == stage.id ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundStyle(Theme.brownLight)
            }
            .buttonStyle(.plain)

            if expandedPromptId == stage.id {
                VStack(alignment: .leading, spacing: 4) {
                    Text("System Prompt")
                        .font(.caption2.bold()).foregroundStyle(Theme.textSecondary)
                        .textCase(.uppercase).tracking(0.5)
                    TextEditor(text: $stage.systemPrompt)
                        .font(.caption)
                        .foregroundStyle(Theme.textPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 120, maxHeight: 240)
                        .padding(10)
                        .background(Theme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                }
            }
        }
    }

    // MARK: - Helpers

    private var jsonParseError: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Could not parse AI response — try re-running the stage.", systemImage: "exclamationmark.triangle")
                .font(.caption.bold()).foregroundStyle(.red.opacity(0.8))
            if !stage.rawOutput.isEmpty {
                ScrollView {
                    Text(stage.rawOutput)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 160)
                .padding(8)
                .background(Theme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
            }
            Button(action: onRerun) {
                Label("Re-run stage", systemImage: "arrow.counterclockwise")
                    .font(.caption.bold()).frame(maxWidth: .infinity)
            }
            .buttonStyle(JadeOutlineButtonStyle())
        }
    }

    private func bulletGroup(title: String, items: [String], icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption2.bold()).foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase).tracking(0.5)
            ForEach(items, id: \.self) { item in
                Label(item, systemImage: icon).font(.caption).foregroundStyle(color)
            }
        }
    }

    // MARK: - Decoders (snake_case-tolerant)

    private static var decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    private var decodedClarifier: ClarifierResponse? {
        guard let data = stage.rawOutput.data(using: .utf8) else { return nil }
        return (try? Self.decoder.decode(ClarifierResponse.self, from: data))
            ?? (try? JSONDecoder().decode(ClarifierResponse.self, from: data))
    }
    private var decodedScope: ScopeResponse? {
        guard let data = stage.rawOutput.data(using: .utf8) else { return nil }
        return (try? Self.decoder.decode(ScopeResponse.self, from: data))
            ?? (try? JSONDecoder().decode(ScopeResponse.self, from: data))
    }
    private var decodedApproach: ApproachResponse? {
        guard let data = stage.rawOutput.data(using: .utf8) else { return nil }
        return (try? Self.decoder.decode(ApproachResponse.self, from: data))
            ?? (try? JSONDecoder().decode(ApproachResponse.self, from: data))
    }
}

// MARK: - Direction card (clarifier)

struct DirectionCard: View {
    let id: String
    let title: String
    let description: String
    let pros: [String]
    let cons: [String]
    let isSelected: Bool
    let onPick: () -> Void

    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header row
            HStack(alignment: .top, spacing: 10) {
                Text(id)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(isSelected ? Theme.jade : Theme.brown))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(expanded ? nil : 2)
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
                } label: {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }
                .buttonStyle(.plain)
            }

            if expanded {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pros").font(.caption2.bold()).foregroundStyle(Theme.jade)
                            .textCase(.uppercase).tracking(0.5)
                        ForEach(pros, id: \.self) { pro in
                            Label(pro, systemImage: "plus.circle.fill")
                                .font(.caption).foregroundStyle(Theme.jade)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cons").font(.caption2.bold()).foregroundStyle(Theme.brown)
                            .textCase(.uppercase).tracking(0.5)
                        ForEach(cons, id: \.self) { con in
                            Label(con, systemImage: "minus.circle.fill")
                                .font(.caption).foregroundStyle(Theme.brown)
                        }
                    }
                }
                .padding(.leading, 38)
            }

            // Pick button
            Button(action: onPick) {
                HStack {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    Text(isSelected ? "Chosen" : "Choose this direction")
                        .font(.caption.bold())
                }
                .foregroundStyle(isSelected ? .white : Theme.brown)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? Theme.brown : Color.clear)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.brown, lineWidth: 1.5))
                )
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isSelected ? Theme.brown.opacity(0.06) : Theme.cream)
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Theme.brown : Theme.border, lineWidth: isSelected ? 1.5 : 1))
        )
    }
}

// MARK: - Simple choice card (scope variants)

struct SimpleChoiceCard: View {
    let id: String
    let label: String
    let description: String
    let isSelected: Bool
    let onPick: () -> Void

    var body: some View {
        Button(action: onPick) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(isSelected ? Theme.jade : Theme.border)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(.subheadline.bold()).foregroundStyle(Theme.textPrimary)
                    Text(description).font(.caption).foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Theme.jade.opacity(0.06) : Theme.cream)
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? Theme.jade : Theme.border, lineWidth: isSelected ? 1.5 : 1))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Approach card

struct ApproachCard: View {
    let approach: ApproachResponse.Approach
    let isSelected: Bool
    let onPick: () -> Void

    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Text(approach.id)
                    .font(.subheadline.bold()).foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(isSelected ? Theme.jade : Theme.brown))

                VStack(alignment: .leading, spacing: 2) {
                    Text(approach.title).font(.subheadline.bold()).foregroundStyle(Theme.textPrimary)
                    Text(approach.description).font(.caption).foregroundStyle(Theme.textSecondary)
                        .lineLimit(expanded ? nil : 2)
                    Text("~\(approach.estimatedHours)h · \(approach.techStack.joined(separator: ", "))")
                        .font(.caption2).foregroundStyle(Theme.textSecondary.opacity(0.7))
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
                } label: {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }
                .buttonStyle(.plain)
            }

            if expanded {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pros").font(.caption2.bold()).foregroundStyle(Theme.jade)
                            .textCase(.uppercase).tracking(0.5)
                        ForEach(approach.pros, id: \.self) { pro in
                            Label(pro, systemImage: "plus.circle.fill")
                                .font(.caption).foregroundStyle(Theme.jade)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cons").font(.caption2.bold()).foregroundStyle(Theme.brown)
                            .textCase(.uppercase).tracking(0.5)
                        ForEach(approach.cons, id: \.self) { con in
                            Label(con, systemImage: "minus.circle.fill")
                                .font(.caption).foregroundStyle(Theme.brown)
                        }
                    }
                }
                .padding(.leading, 38)
            }

            Button(action: onPick) {
                HStack {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    Text(isSelected ? "Chosen" : "Choose this approach").font(.caption.bold())
                }
                .foregroundStyle(isSelected ? .white : Theme.brown)
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? Theme.brown : Color.clear)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.brown, lineWidth: 1.5))
                )
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isSelected ? Theme.brown.opacity(0.06) : Theme.cream)
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Theme.brown : Theme.border, lineWidth: isSelected ? 1.5 : 1))
        )
    }
}
