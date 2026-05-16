import SwiftUI

struct EditMilestoneSheet: View {
    @Binding var milestone: Milestone
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Title
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Title", systemImage: "flag")
                            TextField("Milestone title", text: $milestone.title)
                                .font(.body)
                                .padding(12)
                                .background(Theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                        }
                        .card()

                        // Description
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Description", systemImage: "text.alignleft")
                            TextEditor(text: $milestone.description)
                                .font(.body)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 100)
                                .padding(8)
                                .background(Theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                        }
                        .card()

                        // Hours
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Estimated Hours", systemImage: "clock")
                            HStack {
                                Slider(value: $milestone.hoursRequired, in: 0.5...100, step: 0.5)
                                    .tint(Theme.jade)
                                Text(String(format: "%.1fh", milestone.hoursRequired))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.jade)
                                    .monospacedDigit()
                                    .frame(width: 50)
                            }
                        }
                        .card()

                        // Resources
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                SectionHeader(title: "Resources", systemImage: "link")
                                Spacer()
                                Button {
                                    milestone.resources.append(Resource(name: "", url: "", type: "article"))
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .padding(6)
                                        .background(Circle().fill(Theme.jade))
                                }
                                .buttonStyle(.plain)
                            }

                            if milestone.resources.isEmpty {
                                Text("No resources. Tap + to add one.")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            } else {
                                ForEach($milestone.resources) { $resource in
                                    VStack(spacing: 6) {
                                        TextField("Name", text: $resource.name)
                                            .font(.subheadline)
                                        TextField("URL", text: $resource.url)
                                            .font(.caption)
                                            .autocorrectionDisabled()
                                            .textInputAutocapitalization(.never)
                                    }
                                    .padding(10)
                                    .background(Theme.cream)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            milestone.resources.removeAll { $0.id == resource.id }
                                        } label: {
                                            Label("Delete Resource", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                        .card()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Edit Milestone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.jade)
                }
            }
        }
    }
}
