import SwiftUI

struct HoursSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 1...12

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Focus time")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(String(format: "%.1f hrs / day", value))
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.jade)
                    .monospacedDigit()
            }
            Slider(value: $value, in: range, step: 0.5)
                .tint(Theme.jade)
        }
    }
}
