import Foundation

struct SpeedProfile: Codable {
    var speeds: [String: Double]  // category → velocity factor

    static let categories = ["coding", "design", "writing", "research", "planning"]

    var averageFactor: Double {
        guard !speeds.isEmpty else { return 1.0 }
        return speeds.values.reduce(0, +) / Double(speeds.count)
    }

    func factor(for category: String) -> Double {
        speeds[category] ?? averageFactor
    }

    static func load() -> SpeedProfile? {
        guard let json = UserDefaults.standard.string(forKey: "speedProfile"),
              let data = json.data(using: .utf8),
              let profile = try? JSONDecoder().decode(SpeedProfile.self, from: data)
        else { return nil }
        return profile
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self),
              let json = String(data: data, encoding: .utf8)
        else { return }
        UserDefaults.standard.set(json, forKey: "speedProfile")
    }
}
