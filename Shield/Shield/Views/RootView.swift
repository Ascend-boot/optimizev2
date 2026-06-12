import SwiftUI

/// Routes between onboarding and the home screen.
struct RootView: View {
    @EnvironmentObject private var protection: ProtectionStore

    var body: some View {
        if protection.hasOnboarded {
            HomeView()
        } else {
            OnboardingView()
        }
    }
}

#Preview {
    RootView()
        .environmentObject(ProtectionStore.shared)
        .environmentObject(AppBlockingManager.shared)
        .environmentObject(DNSManager.shared)
        .environmentObject(StrictModeManager.shared)
}
