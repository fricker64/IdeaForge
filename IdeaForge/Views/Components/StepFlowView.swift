import SwiftUI

struct StepFlowView<Content: View>: View {
    let stepCount: Int
    @Binding var currentStep: Int
    let canAdvance: Bool
    let onFinish: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            HStack(spacing: 4) {
                ForEach(0..<stepCount, id: \.self) { step in
                    Capsule()
                        .fill(step <= currentStep ? Theme.jade : Theme.border)
                        .frame(height: 4)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            // Step content
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Navigation
            HStack(spacing: 12) {
                if currentStep > 0 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { currentStep -= 1 }
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(JadeOutlineButtonStyle())
                }

                if currentStep < stepCount - 1 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { currentStep += 1 }
                    } label: {
                        Label("Next", systemImage: "chevron.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(JadeButtonStyle())
                    .disabled(!canAdvance)
                } else {
                    Button {
                        onFinish()
                    } label: {
                        Label("Done", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(JadeButtonStyle())
                    .disabled(!canAdvance)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }
}
