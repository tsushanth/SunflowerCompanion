import SwiftUI

struct WhisperToSamView: View {
    @StateObject private var engine = WhisperToSamEngine()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            header

            Spacer()

            VStack(spacing: 28) {
                pulse

                VStack(spacing: 12) {
                    Text(phaseLabel)
                        .font(.caption.smallCaps())
                        .foregroundStyle(.secondary)
                    Text(currentText)
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .frame(minHeight: 96)
                }
            }

            Spacer()

            controlButton

            Text("Designed for AirPods. Lock the phone and keep walking — Sam listens between sentences.")
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 36)
                .padding(.bottom)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.93, blue: 0.65).opacity(0.55),
                    Color(red: 1.0, green: 0.75, blue: 0.40).opacity(0.25),
                    .clear
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .onAppear {
            Task { await engine.start() }
        }
        .onDisappear { engine.stop() }
    }

    private var header: some View {
        HStack {
            Button { engine.stop(); dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("Whisper to Sam")
                .font(.headline)
            Spacer()
            Color.clear.frame(width: 28, height: 28)
        }
        .padding()
    }

    private var pulse: some View {
        ZStack {
            Circle()
                .fill(pulseColor.opacity(0.18))
                .frame(width: 220, height: 220)
                .scaleEffect(pulseScale)
                .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: engine.phase)
            Circle()
                .fill(pulseColor.opacity(0.34))
                .frame(width: 150, height: 150)
            Image(systemName: phaseIcon)
                .font(.system(size: 56))
                .foregroundStyle(.white)
        }
    }

    private var pulseColor: Color {
        switch engine.phase {
        case .listening: return Color(red: 0.98, green: 0.78, blue: 0.30)
        case .thinking:  return Color(red: 0.60, green: 0.50, blue: 0.85)
        case .speaking:  return Color(red: 0.80, green: 0.55, blue: 0.20)
        case .idle:      return .gray
        }
    }

    private var pulseScale: CGFloat {
        engine.phase == .idle ? 1.0 : 1.06
    }

    private var phaseIcon: String {
        switch engine.phase {
        case .listening: return "waveform"
        case .thinking:  return "ellipsis"
        case .speaking:  return "person.wave.2.fill"
        case .idle:      return "play.fill"
        }
    }

    private var phaseLabel: String {
        switch engine.phase {
        case .listening: return "Listening…"
        case .thinking:  return "Sam is thinking…"
        case .speaking:  return "Sam"
        case .idle:      return "Tap to start"
        }
    }

    private var currentText: String {
        switch engine.phase {
        case .listening: return engine.transcript.isEmpty ? "Talk to Sam — pause when you're done." : engine.transcript
        case .thinking, .speaking: return engine.samReply.isEmpty ? "—" : engine.samReply
        case .idle: return ""
        }
    }

    private var controlButton: some View {
        Button {
            if engine.phase == .idle {
                Task { await engine.start() }
            } else {
                engine.stop()
            }
        } label: {
            Image(systemName: engine.phase == .idle ? "play.fill" : "stop.fill")
                .font(.system(size: 32, weight: .semibold))
                .frame(width: 80, height: 80)
                .foregroundStyle(.white)
                .background(Circle().fill(pulseColor))
                .shadow(color: pulseColor.opacity(0.4), radius: 16, x: 0, y: 8)
        }
    }
}
