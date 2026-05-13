import Foundation

struct PaceOption: Identifiable {
    let id: Double  // the velocity factor itself
    let factor: Double
    let label: String
    let detail: String

    static let all: [PaceOption] = [
        PaceOption(id: 0.5,  factor: 0.5,  label: "Learning as I go",    detail: "I typically take about 2× longer than estimates"),
        PaceOption(id: 0.75, factor: 0.75, label: "Some familiarity",     detail: "I take roughly 25% longer than estimates"),
        PaceOption(id: 1.0,  factor: 1.0,  label: "Average pace",         detail: "Estimates are roughly right for me"),
        PaceOption(id: 1.5,  factor: 1.5,  label: "Strong background",    detail: "I work about 25% faster than estimates"),
        PaceOption(id: 2.0,  factor: 2.0,  label: "Expert",               detail: "I move about 2× faster than typical estimates"),
    ]
}
