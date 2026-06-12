import SwiftUI

@main
struct ShieldApp: App {

    @StateObject private var blocking = AppBlockingManager.shared
    @StateObject private var dns = DNSManager.shared
    @StateObject private var strict = StrictModeManager.shared
    @StateObject private var protection = ProtectionStore.shared

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(blocking)
                .environmentObject(dns)
                .environmentObject(strict)
                .environmentObject(protection)
                .task {
                    blocking.refreshAuthorization()
                    await dns.refreshStatus()
                }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                blocking.refreshAuthorization()
                Task { await dns.refreshStatus() }
            }
        }
    }
}
