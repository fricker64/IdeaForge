import SwiftUI

struct RecordButton: View {
    let isRecording: Bool
    let isTranscribing: Bool
    let onTap: () -> Void
    let averagePower: () -> Float

    @State private var scale: CGFloat = 1.0
    @State private var timer: Timer?

    var body: some View {
        Button(action: onTap) {
            ZStack {
                // Outer glow ring when recording
                if isRecording {
                    Circle()
                        .stroke(Theme.brown.opacity(0.3), lineWidth: 6)
                        .frame(width: 80, height: 80)
                        .scaleEffect(scale)
                        .animation(.easeInOut(duration: 0.15), value: scale)
                }

                Circle()
                    .fill(isRecording ? Theme.brown : Theme.jade)
                    .frame(width: 64, height: 64)
                    .shadow(color: (isRecording ? Theme.brown : Theme.jade).opacity(0.35), radius: 8, y: 4)

                if isTranscribing {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                        .foregroundStyle(.white)
                        .font(.title2)
                }
            }
        }
        .disabled(isTranscribing)
        .onChange(of: isRecording) { _, recording in
            recording ? startPulsing() : stopPulsing()
        }
    }

    private func startPulsing() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            let power = averagePower()
            let normalised = max(0, min(1, (power + 60) / 60))
            scale = 1.0 + CGFloat(normalised) * 0.35
        }
    }

    private func stopPulsing() {
        timer?.invalidate()
        timer = nil
        withAnimation { scale = 1.0 }
    }
}
