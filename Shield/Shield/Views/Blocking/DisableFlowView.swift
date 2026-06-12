import SwiftUI

/// The anti-bypass gate shown when strict mode is on and the user tries to turn
/// protection off. They must EITHER enter the 8-digit accountability code OR
/// start (and later complete) a 24-hour cooldown.
struct DisableFlowView: View {

    @EnvironmentObject private var blocking: AppBlockingManager
    @EnvironmentObject private var strict: StrictModeManager
    @EnvironmentObject private var protection: ProtectionStore
    @Environment(\.dismiss) private var dismiss

    @State private var codeEntry = ""
    @State private var showError = false

    // Drives a live countdown refresh for the cooldown timer.
    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header

                    codeSection

                    Text("or").foregroundStyle(.secondary).font(.footnote)

                    cooldownSection
                }
                .padding(20)
            }
            .navigationTitle("Turn Off Protection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Keep Protected") { dismiss() }
                }
            }
            .onReceive(ticker) { now = $0 }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 48)).foregroundStyle(.tint)
            Text("Strict mode is on")
                .font(.title2.bold())
            Text("To protect you from impulse, disabling needs your accountability code or a 24-hour wait.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }

    private var codeSection: some View {
        VStack(spacing: 12) {
            Text("Enter accountability code")
                .font(.headline)
            TextField("8-digit code", text: $codeEntry)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 24, weight: .semibold, design: .monospaced))
                .tracking(3)
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                .onChange(of: codeEntry) { newValue in
                    codeEntry = String(newValue.filter(\.isNumber).prefix(8))
                }
            if showError {
                Text("That code doesn't match.")
                    .font(.footnote).foregroundStyle(.red)
            }
            Button("Unlock & Turn Off") { tryCode() }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(codeEntry.count != 8)
        }
        .padding()
        .background(Color(.secondarySystemBackground).opacity(0.5), in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private var cooldownSection: some View {
        VStack(spacing: 12) {
            Text("24-hour cooldown").font(.headline)

            if !strict.isCooldownActive {
                Text("Start the timer now. Come back after 24 hours to turn protection off.")
                    .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
                Button("Start 24-Hour Cooldown") { strict.startCooldown() }
                    .buttonStyle(PrimaryButtonStyle())
            } else if strict.isCooldownComplete {
                Text("Cooldown complete.")
                    .font(.footnote).foregroundStyle(.green)
                Button("Turn Off Protection") { disable() }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                Text(strict.cooldownRemainingText + " remaining")
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                    .id(now)   // forces recompute each tick
                Button("Cancel cooldown") { strict.cancelCooldown() }
                    .font(.subheadline)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground).opacity(0.5), in: RoundedRectangle(cornerRadius: 18))
    }

    private func tryCode() {
        if strict.validate(code: codeEntry) {
            disable()
        } else {
            withAnimation { showError = true }
        }
    }

    private func disable() {
        blocking.stopBlocking()
        protection.resetStreak()
        strict.cancelCooldown()
        dismiss()
    }
}
