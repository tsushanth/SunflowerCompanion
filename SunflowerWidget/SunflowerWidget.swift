import WidgetKit
import SwiftUI
import ActivityKit

// MARK: - Home Screen Widget

struct SobrietyEntry: TimelineEntry {
    let date: Date
    let soberDays: Int
    let daysToNextMilestone: Int
    let nextMilestoneTitle: String
}

struct SobrietyProvider: TimelineProvider {
    func placeholder(in context: Context) -> SobrietyEntry {
        .init(date: .now, soberDays: 47, daysToNextMilestone: 13, nextMilestoneTitle: "Two months")
    }

    func getSnapshot(in context: Context, completion: @escaping (SobrietyEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SobrietyEntry>) -> Void) {
        // Refresh at the next midnight so the day count flips on time.
        let now = Date.now
        let cal = Calendar.current
        let tomorrowMidnight = cal.nextDate(after: now, matching: .init(hour: 0, minute: 0), matchingPolicy: .strict) ?? now.addingTimeInterval(3600 * 4)
        let entries = [makeEntry(at: now), makeEntry(at: tomorrowMidnight)]
        completion(.init(entries: entries, policy: .after(tomorrowMidnight)))
    }

    private func makeEntry(at date: Date = .now) -> SobrietyEntry {
        let store = SobrietyStore.shared
        return .init(
            date: date,
            soberDays: store.soberDays,
            daysToNextMilestone: store.daysToNextMilestone,
            nextMilestoneTitle: store.nextMilestone?.title ?? "Two years"
        )
    }
}

private let sunflowerYellow = Color(red: 0.98, green: 0.78, blue: 0.30)
private let sunflowerOrange = Color(red: 0.85, green: 0.55, blue: 0.10)

struct SunflowerWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: SobrietyEntry

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemMedium: medium
        case .systemLarge: large
        case .accessoryRectangular: lockRectangular
        case .accessoryCircular: lockCircular
        case .accessoryInline: Text("🌻 \(entry.soberDays) days sober")
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("🌻")
                Spacer()
                Text("sober")
                    .font(.caption2.smallCaps())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(entry.soberDays)")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
            Text("days")
                .font(.caption2.smallCaps())
                .foregroundStyle(.secondary)
            Text("→ \(entry.nextMilestoneTitle) in \(entry.daysToNextMilestone)")
                .font(.system(size: 10))
                .foregroundStyle(sunflowerOrange)
                .lineLimit(1)
        }
        .padding(12)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [sunflowerYellow.opacity(0.22), sunflowerYellow.opacity(0.08)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var medium: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("🌻 sober")
                    .font(.caption.smallCaps())
                    .foregroundStyle(.secondary)
                Text("\(entry.soberDays)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                Text("days")
                    .font(.caption.smallCaps())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                ProgressRing(progress: progressToNext)
                    .frame(width: 64, height: 64)
                Text(entry.nextMilestoneTitle)
                    .font(.caption.weight(.semibold))
                Text("in \(entry.daysToNextMilestone) days")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [sunflowerYellow.opacity(0.20), .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🌻 Sunflower Companion")
                    .font(.headline)
                Spacer()
            }
            Divider()
            HStack(alignment: .center, spacing: 18) {
                VStack(alignment: .leading) {
                    Text("\(entry.soberDays)")
                        .font(.system(size: 80, weight: .bold, design: .rounded))
                    Text("days sober")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ProgressRing(progress: progressToNext)
                    .frame(width: 96, height: 96)
            }
            Spacer()
            HStack {
                Image(systemName: "sun.max.fill").foregroundStyle(sunflowerOrange)
                Text("\(entry.nextMilestoneTitle) in \(entry.daysToNextMilestone) days")
                    .font(.subheadline.weight(.medium))
            }
        }
        .padding(18)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [sunflowerYellow.opacity(0.20), .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var lockRectangular: some View {
        VStack(alignment: .leading) {
            Text("🌻 \(entry.soberDays) days sober").font(.headline).lineLimit(1)
            Text("\(entry.nextMilestoneTitle) in \(entry.daysToNextMilestone)")
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }

    private var lockCircular: some View {
        Gauge(value: Double(entry.soberDays), in: 0...90) {
            Text("🌻")
        } currentValueLabel: {
            Text("\(entry.soberDays)").font(.system(size: 16, weight: .bold))
        }
        .gaugeStyle(.accessoryCircular)
    }

    private var progressToNext: Double {
        let next = entry.soberDays + entry.daysToNextMilestone
        guard next > 0 else { return 0 }
        return Double(entry.soberDays) / Double(next)
    }
}

private struct ProgressRing: View {
    let progress: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(sunflowerYellow.opacity(0.18), lineWidth: 8)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(sunflowerOrange, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct SunflowerWidget: Widget {
    let kind = "SunflowerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SobrietyProvider()) { entry in
            SunflowerWidgetView(entry: entry)
        }
        .configurationDisplayName("Sober Day Counter")
        .description("Sober days + next milestone — at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// MARK: - Live Activity

struct SobrietyLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SobrietyAttributes.self) { context in
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(sunflowerYellow.opacity(0.22))
                    Text("🌻").font(.title2)
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(context.state.soberDays) days sober")
                        .font(.headline)
                    Text("→ \(context.state.nextMilestoneTitle) in \(context.state.daysToNextMilestone)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "sun.max.fill")
                    .foregroundStyle(sunflowerOrange)
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text("🌻") }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.soberDays)d")
                        .font(.caption.bold())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("days sober").font(.caption2).foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.state.nextMilestoneTitle) in \(context.state.daysToNextMilestone)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Text("🌻")
            } compactTrailing: {
                Text("\(context.state.soberDays)").font(.caption.bold())
            } minimal: {
                Text("🌻")
            }
        }
    }
}

@main
struct SunflowerWidgetBundle: WidgetBundle {
    var body: some Widget {
        SunflowerWidget()
        SobrietyLiveActivity()
    }
}
