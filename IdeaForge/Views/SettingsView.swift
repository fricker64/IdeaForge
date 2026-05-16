import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var templates: [PromptTemplate]
    @Environment(ThemeManager.self) private var themeManager
    @State private var openAIKey = ""
    @State private var claudeKey = ""
    @AppStorage("selectedProvider") private var providerRaw = AIProvider.openAI.rawValue
    @AppStorage("notificationHour") private var notificationHour = 20
    @AppStorage("defaultTemplateID") private var defaultTemplateID = ""
    @AppStorage("velocityFactor") private var velocityFactor: Double = 1.0
    @State private var savedOpenAI: String? = nil
    @State private var savedClaude: String? = nil
    @State private var savedMessage = ""
    @State private var showSpeedTest = false

    var selectedProvider: Binding<AIProvider> {
        Binding(
            get: { AIProvider(rawValue: providerRaw) ?? .openAI },
            set: { providerRaw = $0.rawValue }
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        themeCard
                        providerCard
                        apiKeyCard(
                            title: "OpenAI API Key",
                            icon: "key",
                            stored: savedOpenAI,
                            newValue: $openAIKey,
                            onSave: {
                                KeychainHelper.save(openAIKey, for: KeychainHelper.openAIKey)
                                openAIKey = ""
                                loadStoredKeys()
                                savedMessage = "OpenAI key saved."
                            },
                            onDelete: {
                                KeychainHelper.delete(for: KeychainHelper.openAIKey)
                                savedOpenAI = nil
                            }
                        )
                        apiKeyCard(
                            title: "Claude API Key",
                            icon: "key.fill",
                            stored: savedClaude,
                            newValue: $claudeKey,
                            onSave: {
                                KeychainHelper.save(claudeKey, for: KeychainHelper.claudeKey)
                                claudeKey = ""
                                loadStoredKeys()
                                savedMessage = "Claude key saved."
                            },
                            onDelete: {
                                KeychainHelper.delete(for: KeychainHelper.claudeKey)
                                savedClaude = nil
                            }
                        )
                        if !savedMessage.isEmpty {
                            Text(savedMessage)
                                .font(.caption)
                                .foregroundStyle(Theme.jade)
                        }
                        notificationsCard
                        workPaceCard
                        speedTestCard
                        if !templates.isEmpty { templatesCard }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Settings")
            .onAppear { loadStoredKeys() }
        }
    }

    // MARK: - Theme

    private var themeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Accent Theme", systemImage: "paintbrush")

            VStack(spacing: 8) {
                ForEach(AccentTheme.allCases) { theme in
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            themeManager.activeTheme = theme
                        }
                    } label: {
                        HStack(spacing: 12) {
                            // Theme swatch
                            ZStack {
                                Circle()
                                    .fill(theme.palette.accent)
                                    .frame(width: 28, height: 28)
                                Circle()
                                    .fill(theme.palette.secondary)
                                    .frame(width: 12, height: 12)
                                    .offset(x: 10, y: 10)
                            }
                            .frame(width: 32, height: 32)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(theme.rawValue)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Spacer()

                            if themeManager.activeTheme == theme {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Theme.jade)
                                    .font(.system(size: 18))
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(themeManager.activeTheme == theme
                                      ? theme.palette.accentLight.opacity(0.3)
                                      : Theme.cream)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(themeManager.activeTheme == theme
                                                ? theme.palette.accent
                                                : Theme.border,
                                                lineWidth: themeManager.activeTheme == theme ? 1.5 : 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    // MARK: - Provider

    private var providerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Default AI Provider", systemImage: "cpu")
            Picker("Provider", selection: selectedProvider) {
                ForEach(AIProvider.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
        }
        .card()
    }

    // MARK: - API key card

    private func apiKeyCard(
        title: String,
        icon: String,
        stored: String?,
        newValue: Binding<String>,
        onSave: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title, systemImage: icon)

            if let stored {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.jade)
                    Text(stored)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                    Spacer()
                    Button(role: .destructive, action: onDelete) {
                        Image(systemName: "trash")
                            .foregroundStyle(Theme.brown)
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .background(Theme.jadeLight.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.jade.opacity(0.25), lineWidth: 1))
            } else {
                SecureField("Paste API key…", text: newValue)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))

                if !newValue.wrappedValue.isEmpty {
                    Button("Save Key", action: onSave)
                        .buttonStyle(JadeButtonStyle())
                }
            }
        }
        .card()
    }

    // MARK: - Notifications

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Daily Review Reminder", systemImage: "bell")
            HStack {
                Text("Remind me at")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Stepper("\(notificationHour):00", value: $notificationHour, in: 6...23)
                    .labelsHidden()
                    .onChange(of: notificationHour) { _, hour in
                        NotificationService.shared.scheduleDailyReview(hour: hour)
                    }
                Text(String(format: "%d:%02d", notificationHour, 0))
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.jade)
                    .monospacedDigit()
                    .fixedSize()
            }
        }
        .card()
    }

    // MARK: - Work pace

    private var workPaceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "My Work Pace", systemImage: "gauge.with.dots.needle.67percent")
            Text("Adjusts time estimates in plan view to reflect how fast you work relative to AI predictions.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            VStack(spacing: 8) {
                ForEach(PaceOption.all) { option in
                    Button {
                        velocityFactor = option.factor
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: velocityFactor == option.factor ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(velocityFactor == option.factor ? Theme.jade : Theme.border)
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
                                .fill(velocityFactor == option.factor ? Theme.jade.opacity(0.06) : Theme.cream)
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(velocityFactor == option.factor ? Theme.jade : Theme.border,
                                            lineWidth: velocityFactor == option.factor ? 1.5 : 1))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    // MARK: - Speed Test

    private var speedTestCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Speed Calibration", systemImage: "gauge.with.dots.needle.67percent")

            if let profile = SpeedProfile.load() {
                // Show current profile summary
                VStack(spacing: 6) {
                    ForEach(SpeedProfile.categories, id: \.self) { cat in
                        if let factor = profile.speeds[cat] {
                            HStack {
                                Text(cat.capitalized)
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                Text(String(format: "%.1fx", factor))
                                    .font(.caption.bold())
                                    .foregroundStyle(Theme.jade)
                            }
                        }
                    }
                }
                .padding(10)
                .background(Theme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            Button {
                showSpeedTest = true
            } label: {
                Label(SpeedProfile.load() != nil ? "Retake Speed Test" : "Take Speed Test", systemImage: "stopwatch")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(JadeOutlineButtonStyle())
        }
        .card()
        .sheet(isPresented: $showSpeedTest) {
            SpeedTestView()
        }
    }

    // MARK: - Templates

    private var templatesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Default Prompt Template", systemImage: "text.alignleft")
            VStack(spacing: 8) {
                ForEach(templates) { template in
                    Button {
                        defaultTemplateID = template.name
                        templates.forEach { $0.isDefault = $0.name == template.name }
                    } label: {
                        HStack {
                            Text(template.name)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            if template.isDefault || defaultTemplateID == template.name {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Theme.jade)
                                    .font(.subheadline.bold())
                            }
                        }
                        .padding(12)
                        .background(
                            (template.isDefault || defaultTemplateID == template.name)
                                ? Theme.jadeLight.opacity(0.25)
                                : Theme.cream
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    // MARK: - Helpers

    private func loadStoredKeys() {
        savedOpenAI = maskedKey(KeychainHelper.load(for: KeychainHelper.openAIKey))
        savedClaude = maskedKey(KeychainHelper.load(for: KeychainHelper.claudeKey))
    }

    private func maskedKey(_ key: String?) -> String? {
        guard let key, !key.isEmpty else { return nil }
        if key.count <= 10 { return String(repeating: "•", count: key.count) }
        return "\(key.prefix(6))••••••••\(key.suffix(4))"
    }
}
