import Foundation
import ActivityKit

struct SobrietyAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var soberDays: Int
        var daysToNextMilestone: Int
        var nextMilestoneTitle: String
    }
    var startedAt: Date
}
