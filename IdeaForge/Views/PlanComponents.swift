import SwiftUI
import SafariServices

// MARK: - Day Card

struct DayCard: View {
    let entry: DayEntry
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
            } label: {
                HStack {
                    Text("Day \(entry.day)")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.jade)
                    Spacer()
                    Text("\(entry.tasks.count) task\(entry.tasks.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Theme.brownLight)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Theme.jadeLight.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.jade.opacity(0.25), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(entry.tasks, id: \.self) { task in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(Theme.jade)
                                .frame(width: 6, height: 6)
                                .padding(.top, 5)
                            Text(task)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
    }
}

// MARK: - Milestone Card

struct MilestoneCard: View {
    let milestone: Milestone
    let isExpanded: Bool
    let onTap: () -> Void
    let onResourceTap: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            Button(action: onTap) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "flag.fill")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(7)
                        .background(Circle().fill(Theme.brown))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(milestone.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Text(String(format: "%.0f hours", milestone.hoursRequired))
                            .font(.caption)
                            .foregroundStyle(Theme.brownLight)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Theme.brownLight)
                        .padding(.top, 4)
                }
                .padding(12)
                .background(Theme.brownLight.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.brownLight.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    Text(milestone.description)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    if !milestone.resources.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Resources")
                                .font(.caption.bold())
                                .foregroundStyle(Theme.brown)
                                .tracking(0.8)

                            ForEach(milestone.resources) { resource in
                                Button {
                                    if let url = URL(string: resource.url) { onResourceTap(url) }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: iconFor(resource.type))
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                            .padding(5)
                                            .background(Circle().fill(Theme.jade))
                                        Text(resource.name)
                                            .font(.subheadline)
                                            .foregroundStyle(Theme.jade)
                                        Spacer()
                                        Image(systemName: "arrow.up.right")
                                            .font(.caption2)
                                            .foregroundStyle(Theme.jade.opacity(0.6))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(Theme.jadeLight.opacity(0.2))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Theme.jade.opacity(0.2), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(12)
            }
        }
    }

    private func iconFor(_ type: String) -> String {
        switch type.lowercased() {
        case "video":  return "play.fill"
        case "course": return "graduationcap.fill"
        case "docs":   return "doc.text.fill"
        default:       return "link"
        }
    }
}

// MARK: - Safari wrapper

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

extension Int: @retroactive Identifiable {
    public var id: Int { self }
}
