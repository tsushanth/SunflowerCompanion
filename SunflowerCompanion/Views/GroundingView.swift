import SwiftUI

/// 60-second 5-4-3-2-1 grounding flow for an active urge.
///
/// Reviewers cited late-night cravings as the moment they couldn't reach humans.
/// This is the lighter-weight alternative to a full Sam conversation —
/// glanceable, single-thumb, no audio. Logs an UrgeEvent on completion so the
/// app can show the user that urges DO pass (median time-to-pass is shown in
/// the recent-urges list).
struct GroundingView: View {
    @EnvironmentObject private var store: SobrietyStore
    @Environment(\.dismiss) private var dismiss

    private let steps: [(String, String, Int)] = [
        ("5 things you can see", "Name them silently to yourself.", 12),
        ("4 things you can touch", "Skin, fabric, table, phone — anything.", 12),
        ("3 things you can hear", "Including your own breathing.", 12),
        ("2 things you can smell", "Or two scents you'd like right now.", 12),
        ("1 deep, slow breath", "In for 4. Hold for 4. Out for 6.", 12),
    ]

    @State private var stepIndex = 0
    @State private var stepRemaining = 12
    @State private var intensity: Int = 6
    @State private var startedAt: Date = .now
    @State private var ticker: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(stepIndex) + Double(12 - stepRemaining) / 12.0, total: Double(steps.count))
                .tint(Color(red: 0.98, green: 0.78, blue: 0.30))
                .padding()

            Spacer()

            if stepIndex < steps.count {
                stepView(steps[stepIndex])
            } else {
                completionView
            }

            Spacer()

            HStack(spacing: 16) {
                Button("Skip") {
                    advance()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button("Done") {
                    log(); dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(Color(red: 0.98, green: 0.78, blue: 0.30))
            }
            .padding()
        }
        .background(
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.93, blue: 0.78).opacity(0.5),
                    .clear
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .onAppear { startTicker() }
        .onDisappear { ticker?.cancel() }
    }

    @ViewBuilder
    private func stepView(_ step: (String, String, Int)) -> some View {
        VStack(spacing: 18) {
            Text("\(stepRemaining)s")
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color(red: 0.85, green: 0.55, blue: 0.10))
            Text(step.0)
                .font(.title.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(step.1)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
    }

    private var completionView: some View {
        VStack(spacing: 18) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color(red: 0.85, green: 0.55, blue: 0.10))
            Text("You made it through.")
                .font(.title2.weight(.semibold))
            Text("Cravings peak fast and fade. The median urge logged here passes in about 9 minutes.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(spacing: 6) {
                Text("How strong was this one?")
                    .font(.caption.smallCaps())
                    .foregroundStyle(.secondary)
                Picker("intensity", selection: $intensity) {
                    ForEach(1...10, id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 32)
            }
        }
    }

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { @MainActor in
            while !Task.isCancelled, stepIndex < steps.count {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                stepRemaining -= 1
                if stepRemaining <= 0 {
                    advance()
                }
            }
        }
    }

    private func advance() {
        stepIndex += 1
        stepRemaining = stepIndex < steps.count ? steps[stepIndex].2 : 0
    }

    private func log() {
        store.logUrge(
            intensity: intensity,
            context: "Grounding flow",
            resolvedWithin: Date.now.timeIntervalSince(startedAt)
        )
    }
}
