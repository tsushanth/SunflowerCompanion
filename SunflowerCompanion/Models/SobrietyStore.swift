import Foundation
import Combine

/// App-Group-backed store so Widget + Live Activity + main app share the same streak state.
/// Swap the `seed*()` helpers for calls against Sunflower's existing user-state API.
final class SobrietyStore: ObservableObject {
    static let shared = SobrietyStore()

    static let appGroupID = "group.sunflowersober.companion"
    private static let startDateKey = "sobriety.startDate"
    private static let urgesKey = "sobriety.urges.v1"

    @Published private(set) var startDate: Date
    @Published private(set) var urges: [UrgeEvent] = []

    private let defaults: UserDefaults

    private init() {
        self.defaults = UserDefaults(suiteName: Self.appGroupID) ?? .standard
        if let stored = defaults.object(forKey: Self.startDateKey) as? Date {
            self.startDate = stored
        } else {
            // Demo default: 47 days. Drop this when wiring to the real user state.
            self.startDate = Calendar.current.date(byAdding: .day, value: -47, to: .now) ?? .now
            defaults.set(self.startDate, forKey: Self.startDateKey)
        }
        if let data = defaults.data(forKey: Self.urgesKey),
           let decoded = try? JSONDecoder().decode([UrgeEvent].self, from: data) {
            self.urges = decoded
        }
    }

    // MARK: Derived

    var soberDays: Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: startDate)
        let now = cal.startOfDay(for: .now)
        return max(0, cal.dateComponents([.day], from: start, to: now).day ?? 0)
    }

    var nextMilestone: Milestone? {
        Milestone.ladder.first { $0.days > soberDays }
    }

    var daysToNextMilestone: Int {
        guard let m = nextMilestone else { return 0 }
        return max(0, m.days - soberDays)
    }

    var urgesThisWeek: Int {
        let cutoff = Date.now.addingTimeInterval(-7 * 24 * 3600)
        return urges.filter { $0.at >= cutoff }.count
    }

    // MARK: Mutations

    func reset(to date: Date = .now) {
        startDate = date
        defaults.set(date, forKey: Self.startDateKey)
    }

    func logUrge(intensity: Int, context: String? = nil, resolvedWithin: TimeInterval? = nil) {
        let event = UrgeEvent(intensity: intensity, context: context, resolvedWithin: resolvedWithin)
        urges.insert(event, at: 0)
        persistUrges()
    }

    private func persistUrges() {
        if let data = try? JSONEncoder().encode(urges) {
            defaults.set(data, forKey: Self.urgesKey)
        }
    }
}
