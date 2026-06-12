import SwiftUI

struct HomeView: View {

    @EnvironmentObject private var blocking: AppBlockingManager
    @EnvironmentObject private var dns: DNSManager
    @EnvironmentObject private var strict: StrictModeManager
    @EnvironmentObject private var protection: ProtectionStore

    @State private var showPicker = false
    @State private var showBreathing = false
    @State private var showDisableFlow = false

    private var isProtected: Bool { blocking.isBlocking || dns.status == .on }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    statusCard
                    streakCard
                    controlsCard
                    panicButton
                    checklistReminder
                }
                .padding(20)
            }
            .navigationTitle("Shield")
            .background(Color(.systemGroupedBackground))
            .familyActivityPicker(isPresented: $showPicker, selection: $blocking.selection)
            .onChange(of: blocking.selection) { _ in
                if blocking.isBlocking { blocking.startBlocking() }   // re-apply with new selection
            }
            .sheet(isPresented: $showBreathing) { BreathingView() }
            .sheet(isPresented: $showDisableFlow) { DisableFlowView() }
        }
    }

    // MARK: - Cards

    private var statusCard: some View {
        VStack(spacing: 14) {
            Image(systemName: isProtected ? "shield.lefthalf.filled" : "shield.slash")
                .font(.system(size: 60, weight: .semibold))
                .foregroundStyle(isProtected ? Color.green : Color.secondary)
            Text(isProtected ? "Protected" : "Not Protected")
                .font(.title.bold())
            HStack(spacing: 16) {
                MiniStatus(label: "Apps", isOn: blocking.isBlocking)
                MiniStatus(label: "Adult content", isOn: dns.status == .on)
                MiniStatus(label: "Strict", isOn: strict.isEnabled)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var streakCard: some View {
        HStack {
            Image(systemName: "flame.fill")
                .font(.title)
                .foregroundStyle(.orange)
            VStack(alignment: .leading) {
                Text("\(protection.dayStreak)")
                    .font(.system(size: 34, weight: .bold))
                Text(protection.dayStreak == 1 ? "day streak" : "day streak")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var controlsCard: some View {
        VStack(spacing: 0) {
            ControlRow(
                icon: "apps.iphone",
                title: "App blocking",
                subtitle: blocking.isBlocking ? "On" : "Off",
                isOn: blocking.isBlocking
            ) {
                if blocking.isBlocking {
                    requestDisable()
                } else {
                    if blocking.hasSelection {
                        blocking.startBlocking()
                        protection.beginStreakIfNeeded()
                    } else {
                        showPicker = true
                    }
                }
            }
            Divider().padding(.leading, 56)
            Button { showPicker = true } label: {
                ControlRowLabel(icon: "square.grid.2x2", title: "Edit blocked apps", subtitle: nil, accessory: .chevron)
            }.buttonStyle(.plain)
            Divider().padding(.leading, 56)
            ControlRow(
                icon: "network.badge.shield.half.filled",
                title: "Adult content filter",
                subtitle: dns.status.label,
                isOn: dns.status == .on
            ) {
                Task {
                    if dns.status == .on { await dns.disable() } else { await dns.enable() }
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var panicButton: some View {
        Button { showBreathing = true } label: {
            HStack {
                Image(systemName: "wind")
                Text("Panic — Breathe for 60s")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(LinearGradient(colors: [.blue, .indigo], startPoint: .leading, endPoint: .trailing))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    @ViewBuilder
    private var checklistReminder: some View {
        if !(protection.didSetScreenTimePasscode && protection.didDisableAppDeletion) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text("Finish locking down iOS: set a Screen Time passcode (held by a friend) and disable deleting apps.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Disable gating

    private func requestDisable() {
        if strict.isEnabled {
            showDisableFlow = true
        } else {
            blocking.stopBlocking()
            protection.resetStreak()
        }
    }
}

// MARK: - Components

private struct MiniStatus: View {
    let label: String
    let isOn: Bool
    var body: some View {
        VStack(spacing: 6) {
            Circle().fill(isOn ? .green : .secondary.opacity(0.4)).frame(width: 12, height: 12)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

private enum RowAccessory { case toggle(Bool), chevron }

private struct ControlRow: View {
    let icon: String
    let title: String
    let subtitle: String?
    let isOn: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ControlRowLabel(icon: icon, title: title, subtitle: subtitle, accessory: .toggle(isOn))
        }
        .buttonStyle(.plain)
    }
}

private struct ControlRowLabel: View {
    let icon: String
    let title: String
    let subtitle: String?
    let accessory: RowAccessory
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3).frame(width: 28)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body)
                if let subtitle { Text(subtitle).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer()
            switch accessory {
            case .toggle(let on):
                Text(on ? "On" : "Off")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(on ? Color.green : Color.secondary)
            case .chevron:
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .contentShape(Rectangle())
    }
}

#Preview {
    HomeView()
        .environmentObject(AppBlockingManager.shared)
        .environmentObject(DNSManager.shared)
        .environmentObject(StrictModeManager.shared)
        .environmentObject(ProtectionStore.shared)
}
