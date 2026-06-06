import Foundation

struct Milestone: Identifiable, Hashable {
    let id = UUID()
    let days: Int
    let title: String
    let glyph: String

    static let ladder: [Milestone] = [
        .init(days: 1,   title: "Day 1",          glyph: "sunflower"),
        .init(days: 3,   title: "72 hours",       glyph: "sunflower"),
        .init(days: 7,   title: "One week",       glyph: "sunflower"),
        .init(days: 14,  title: "Two weeks",      glyph: "sunflower"),
        .init(days: 30,  title: "One month",      glyph: "sunflower"),
        .init(days: 60,  title: "Two months",     glyph: "sunflower"),
        .init(days: 90,  title: "Ninety days",    glyph: "sunflower"),
        .init(days: 180, title: "Six months",     glyph: "sunflower"),
        .init(days: 365, title: "One year",       glyph: "sunflower"),
        .init(days: 730, title: "Two years",      glyph: "sunflower"),
    ]
}

struct UrgeEvent: Codable, Identifiable, Hashable {
    let id: UUID
    let at: Date
    let intensity: Int  // 1-10
    let context: String?
    let resolvedWithin: TimeInterval?  // seconds the urge lasted before passing

    init(
        id: UUID = UUID(),
        at: Date = .now,
        intensity: Int,
        context: String? = nil,
        resolvedWithin: TimeInterval? = nil
    ) {
        self.id = id
        self.at = at
        self.intensity = intensity
        self.context = context
        self.resolvedWithin = resolvedWithin
    }
}
