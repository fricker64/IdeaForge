import SwiftUI

struct EditDaySheet: View {
    @Binding var entry: DayEntry
    @Environment(\.dismiss) private var dismiss
    @State private var newTask = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Day \(entry.day) Tasks", systemImage: "checklist")

                            ForEach(entry.tasks.indices, id: \.self) { index in
                                HStack(spacing: 10) {
                                    Image(systemName: "line.3.horizontal")
                                        .foregroundStyle(Theme.brownLight)
                                        .font(.caption)
                                    TextField("Task", text: Binding(
                                        get: { entry.tasks[index] },
                                        set: { entry.tasks[index] = $0 }
                                    ))
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textPrimary)

                                    Button {
                                        entry.tasks.remove(at: index)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(Theme.brownLight)
                                            .font(.subheadline)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(10)
                                .background(Theme.cream)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                            }

                            // Add new task
                            HStack(spacing: 10) {
                                TextField("New task...", text: $newTask)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textPrimary)

                                Button {
                                    let trimmed = newTask.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !trimmed.isEmpty else { return }
                                    entry.tasks.append(trimmed)
                                    newTask = ""
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(Theme.jade)
                                        .font(.title3)
                                }
                                .buttonStyle(.plain)
                                .disabled(newTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            }
                            .padding(10)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.jade.opacity(0.3), lineWidth: 1))
                        }
                        .card()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Edit Day \(entry.day)")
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
