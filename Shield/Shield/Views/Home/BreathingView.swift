import SwiftUI

/// A 60-second guided breathing exercise used by the panic button.
/// Cycles inhale (4s) → hold (4s) → exhale (4s) with an animated circle.
struct BreathingView: View {

    @Environment(\.dismiss) private var dismiss

    private enum Phase: CaseIterable {
        case inhale, hold, exhale
        var label: String {
            switch self {
            case .inhale: return "Breathe in"
            case .hold:   return "Hold"
            case .exhale: return "Breathe out"
            }
        }
        var duration: Double { 4 }
        var scale: CGFloat {
            switch self {
            case .inhale: return 1.0
            case .hold:   return 1.0
            case .exhale: return 0.55
            }
        }
    }

    @State private var remaining = 60
    // Starts on .exhale so the first advancePhase() moves to .inhale (expand).
    @State private var phase: Phase = .exhale
    @State private var scale: CGFloat = 0.55
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, .black], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text(remaining > 0 ? "Stay with it" : "Well done")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)

                ZStack {
                    Circle()
                        .fill(.white.opacity(0.12))
                        .frame(width: 260, height: 260)
                    Circle()
                        .fill(.white.opacity(0.25))
                        .frame(width: 260, height: 260)
                        .scaleEffect(scale)
                    Text(phase.label)
                        .font(.title.bold())
                        .foregroundStyle(.white)
                }
                .frame(height: 280)

                Text("\(remaining)s")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                Button(remaining > 0 ? "End early" : "Done") { dismiss() }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28).padding(.vertical, 14)
                    .background(.white.opacity(0.15), in: Capsule())
            }
            .padding()
        }
        .onAppear(perform: start)
        .onDisappear { timer?.invalidate() }
    }

    private func start() {
        advancePhase()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            guard remaining > 0 else { t.invalidate(); return }
            remaining -= 1
            if remaining % Int(Phase.inhale.duration) == 0 { advancePhase() }
        }
    }

    private func advancePhase() {
        let all = Phase.allCases
        let next = all[(all.firstIndex(of: phase)! + 1) % all.count]
        phase = next
        withAnimation(.easeInOut(duration: phase.duration)) {
            scale = phase.scale
        }
    }
}

#Preview { BreathingView() }
