import SwiftUI
import FamilyControls

/// A multi-step onboarding flow in the style of typical blocker apps:
/// welcome → authorize → pick apps → encrypted DNS → strict mode code → checklist.
struct OnboardingView: View {

    @EnvironmentObject private var blocking: AppBlockingManager
    @EnvironmentObject private var dns: DNSManager
    @EnvironmentObject private var strict: StrictModeManager
    @EnvironmentObject private var protection: ProtectionStore

    @State private var step: Step = .welcome
    @State private var showPicker = false
    @State private var revealedCode: String?

    enum Step: Int, CaseIterable {
        case welcome, authorize, pickApps, dns, strictCode, checklist
    }

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 28)

            footer
        }
        .background(Color(.systemBackground))
        .familyActivityPicker(isPresented: $showPicker, selection: $blocking.selection)
    }

    // MARK: - Step content

    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome:    welcomeStep
        case .authorize:  authorizeStep
        case .pickApps:   pickAppsStep
        case .dns:        dnsStep
        case .strictCode: strictCodeStep
        case .checklist:  checklistStep
        }
    }

    private var welcomeStep: some View {
        OnboardingScaffold(
            icon: "shield.lefthalf.filled",
            title: "Welcome to Shield",
            subtitle: "Block distracting apps and adult content, and make it hard to turn off in a weak moment."
        ) {
            FeatureRow(icon: "apps.iphone", text: "Block apps & categories with Screen Time")
            FeatureRow(icon: "lock.shield", text: "Filter adult content with encrypted DNS")
            FeatureRow(icon: "hand.raised.fill", text: "Anti-bypass strict mode")
        }
    }

    private var authorizeStep: some View {
        OnboardingScaffold(
            icon: "checkmark.shield.fill",
            title: "Allow Screen Time",
            subtitle: "Shield needs Family Controls permission to block apps for you. Tap below and approve the system prompt."
        ) {
            StatusPill(
                title: blocking.isAuthorized ? "Authorized" : "Not authorized",
                isOn: blocking.isAuthorized
            )
            Button(blocking.isAuthorized ? "Re-check" : "Allow Screen Time Access") {
                Task { await blocking.requestAuthorization() }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 8)
        }
    }

    private var pickAppsStep: some View {
        OnboardingScaffold(
            icon: "square.grid.2x2.fill",
            title: "Choose what to block",
            subtitle: "Pick the apps, categories, and websites you want Shield to block 24/7."
        ) {
            StatusPill(
                title: blocking.hasSelection ? "Selection saved" : "Nothing selected yet",
                isOn: blocking.hasSelection
            )
            Button("Pick Apps & Categories") { showPicker = true }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!blocking.isAuthorized)
                .padding(.top, 8)
            if !blocking.isAuthorized {
                Text("Authorize Screen Time first.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var dnsStep: some View {
        OnboardingScaffold(
            icon: "network.badge.shield.half.filled",
            title: "Block adult content",
            subtitle: "Turn on system-wide encrypted DNS (CleanBrowsing Family Filter) to block adult sites on every network."
        ) {
            StatusPill(title: "Encrypted DNS: \(dns.status.label)", isOn: dns.status == .on)
            Button("Enable Encrypted DNS") {
                Task { await dns.enable() }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 8)
            Text("You can skip this and enable it later from the home screen.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var strictCodeStep: some View {
        OnboardingScaffold(
            icon: "key.fill",
            title: "Strict Mode",
            subtitle: "With strict mode on, turning protection off requires this 8-digit code OR a 24-hour wait. Give the code to a trusted friend — you will not see it again."
        ) {
            Toggle("Enable Strict Mode", isOn: $strict.isEnabled)
                .padding(.vertical, 4)

            if strict.isEnabled {
                if let code = revealedCode {
                    VStack(spacing: 8) {
                        Text("Accountability code")
                            .font(.footnote).foregroundStyle(.secondary)
                        Text(code)
                            .font(.system(size: 34, weight: .bold, design: .monospaced))
                            .tracking(4)
                        Text("Write it down and hand it to your accountability partner now.")
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                } else {
                    Button("Reveal my code (once)") {
                        revealedCode = strict.revealCodeForSetup()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
        }
    }

    private var checklistStep: some View {
        OnboardingScaffold(
            icon: "checklist",
            title: "Lock it down",
            subtitle: "These iOS settings stop you from simply deleting Shield or disabling Screen Time. Do them now."
        ) {
            ChecklistRow(
                title: "Set a Screen Time passcode",
                detail: "Settings → Screen Time → Lock Screen Time Settings. Have a trusted person enter it so you don't know it.",
                isOn: $protection.didSetScreenTimePasscode
            )
            ChecklistRow(
                title: "Disable deleting apps",
                detail: "Settings → Screen Time → Content & Privacy Restrictions → iTunes & App Store Purchases → Deleting Apps → Don't Allow.",
                isOn: $protection.didDisableAppDeletion
            )
        }
    }

    // MARK: - Footer / navigation

    private var footer: some View {
        VStack(spacing: 12) {
            StepDots(count: Step.allCases.count, index: step.rawValue)
            Button(isLastStep ? "Finish Setup" : "Continue", action: advance)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canAdvance)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
    }

    private var isLastStep: Bool { step == Step.allCases.last }

    private var canAdvance: Bool {
        switch step {
        case .authorize: return blocking.isAuthorized
        default:         return true
        }
    }

    private func advance() {
        if isLastStep {
            if blocking.hasSelection { blocking.startBlocking() }
            protection.beginStreakIfNeeded()
            protection.hasOnboarded = true
            return
        }
        if let next = Step(rawValue: step.rawValue + 1) {
            withAnimation { step = next }
        }
    }
}

// MARK: - Reusable onboarding pieces

private struct OnboardingScaffold<Content: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 12)
            Image(systemName: icon)
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(.tint)
            Text(title)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            VStack(spacing: 12) { content }
                .padding(.top, 8)
            Spacer(minLength: 12)
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .frame(width: 30)
                .foregroundStyle(.tint)
            Text(text).font(.callout)
            Spacer()
        }
    }
}

private struct ChecklistRow: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool
    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isOn ? Color.green : Color.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct StatusPill: View {
    let title: String
    let isOn: Bool
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(isOn ? .green : .secondary).frame(width: 10, height: 10)
            Text(title).font(.callout.weight(.medium))
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Color(.secondarySystemBackground), in: Capsule())
    }
}

private struct StepDots: View {
    let count: Int
    let index: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i == index ? Color.accentColor : Color.secondary.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.accentColor.opacity(configuration.isPressed ? 0.8 : 1))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
