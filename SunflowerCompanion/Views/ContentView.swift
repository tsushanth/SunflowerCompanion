import SwiftUI
import ActivityKit

struct ContentView: View {
    @EnvironmentObject private var store: SobrietyStore
    @State private var showingVoice = false
    @State private var showingGrounding = false
    @State private var liveActivityAlert: LiveActivityAlert?
    @State private var activeActivityID: String?

    private let sunflowerYellow = Color(red: 0.98, green: 0.78, blue: 0.30)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    StreakHero(days: store.soberDays, daysToNext: store.daysToNextMilestone, next: store.nextMilestone)

                    UrgeButton {
                        showingGrounding = true
                    }
                    .padding(.horizontal)

                    VStack(spacing: 12) {
                        FeatureRow(
                            icon: "waveform",
                            tint: sunflowerYellow,
                            title: "Whisper to Sam",
                            subtitle: "Voice-only. Tap once, talk through it with AirPods.",
                            cta: "Start"
                        ) { showingVoice = true }

                        FeatureRow(
                            icon: "rectangle.on.rectangle.angled",
                            tint: sunflowerYellow,
                            title: "Home Screen widget",
                            subtitle: "Sober days + sunflower bloom. Long-press home → add widget.",
                            cta: nil
                        ) { }

                        FeatureRow(
                            icon: "lock.iphone",
                            tint: sunflowerYellow,
                            title: "Lock Screen Live Activity",
                            subtitle: activeActivityID == nil
                                ? "Day count + days to next milestone."
                                : "Running — lock the phone to see it.",
                            cta: activeActivityID == nil ? "Start" : "Stop"
                        ) {
                            activeActivityID == nil ? startLiveActivity() : stopLiveActivity()
                        }
                    }
                    .padding(.horizontal)

                    UrgeHistorySection(urges: Array(store.urges.prefix(5)))
                }
                .padding(.vertical)
            }
            .navigationTitle("Sunflower Companion")
            .sheet(isPresented: $showingVoice) { WhisperToSamView() }
            .sheet(isPresented: $showingGrounding) {
                GroundingView()
                    .environmentObject(store)
            }
            .alert(item: $liveActivityAlert) { alert in
                Alert(title: Text(alert.title), message: Text(alert.message), dismissButton: .default(Text("OK")))
            }
            .onAppear {
                activeActivityID = Activity<SobrietyAttributes>.activities.first?.id
            }
        }
    }

    private func startLiveActivity() {
        let info = ActivityAuthorizationInfo()
        guard info.areActivitiesEnabled else {
            liveActivityAlert = .init(
                title: "Live Activities are off",
                message: "Settings → Sunflower Companion → Live Activities → on."
            )
            return
        }

        let attrs = SobrietyAttributes(startedAt: store.startDate)
        let state = SobrietyAttributes.ContentState(
            soberDays: store.soberDays,
            daysToNextMilestone: store.daysToNextMilestone,
            nextMilestoneTitle: store.nextMilestone?.title ?? "Two years"
        )
        do {
            let activity = try Activity<SobrietyAttributes>.request(
                attributes: attrs,
                content: .init(state: state, staleDate: .now.addingTimeInterval(60 * 60 * 24)),
                pushType: nil
            )
            activeActivityID = activity.id
            liveActivityAlert = .init(
                title: "Live Activity started",
                message: "Lock your phone (⌘+L in simulator) to see it on the lock screen."
            )
        } catch {
            liveActivityAlert = .init(title: "Couldn't start", message: error.localizedDescription)
        }
    }

    private func stopLiveActivity() {
        Task {
            for activity in Activity<SobrietyAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            await MainActor.run { activeActivityID = nil }
        }
    }
}

private struct StreakHero: View {
    let days: Int
    let daysToNext: Int
    let next: Milestone?

    var body: some View {
        VStack(spacing: 12) {
            Text("\(days)")
                .font(.system(size: 84, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text("days sober")
                .font(.title3)
                .foregroundStyle(.secondary)

            if let next {
                HStack(spacing: 4) {
                    Image(systemName: "sun.max.fill")
                    Text("\(daysToNext) days to \(next.title)")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color(red: 0.85, green: 0.55, blue: 0.10))
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color(red: 0.98, green: 0.78, blue: 0.30).opacity(0.18), in: Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.91, blue: 0.55).opacity(0.45),
                    Color(red: 1.0, green: 0.81, blue: 0.38).opacity(0.18),
                    .clear
                ],
                startPoint: .top, endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal)
    }
}

private struct UrgeButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "wind")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 1) {
                    Text("I'm having an urge")
                        .font(.headline)
                    Text("60-second grounding. No log-in required.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .background(Color(red: 0.96, green: 0.65, blue: 0.55).opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }
}

private struct FeatureRow: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    let cta: String?
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .frame(width: 40, height: 40)
                .foregroundStyle(tint)
                .background(tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let cta {
                Button(cta, action: action)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct UrgeHistorySection: View {
    let urges: [UrgeEvent]

    var body: some View {
        if !urges.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recent urges")
                    .font(.headline)
                    .padding(.horizontal)
                ForEach(urges) { u in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(u.at, format: .dateTime.weekday().hour().minute())
                                .font(.subheadline.weight(.medium))
                            Text("Intensity \(u.intensity)/10")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let resolved = u.resolvedWithin {
                            Text("passed in \(Int(resolved/60))m")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal)
                }
            }
        }
    }
}

struct LiveActivityAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}
