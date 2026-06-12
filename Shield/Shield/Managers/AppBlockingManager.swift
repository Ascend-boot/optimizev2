import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Owns everything related to Screen Time app blocking:
///  - Family Controls authorization
///  - The current `FamilyActivitySelection`
///  - Applying / removing the shield via `ManagedSettingsStore`
///  - Starting / stopping the 24/7 `DeviceActivity` schedule that keeps it enforced
@MainActor
final class AppBlockingManager: ObservableObject {

    static let shared = AppBlockingManager()

    private let store = ManagedSettingsStore(named: .shield)
    private let center = DeviceActivityCenter()

    @Published var authorizationStatus: AuthorizationStatus = AuthorizationCenter.shared.authorizationStatus
    @Published var selection = SharedStore.shared.selection {
        didSet { SharedStore.shared.selection = selection }
    }
    @Published var isBlocking = SharedStore.shared.blockingEnabled

    private init() {}

    var isAuthorized: Bool { authorizationStatus == .approved }

    var hasSelection: Bool {
        !selection.applicationTokens.isEmpty ||
        !selection.categoryTokens.isEmpty ||
        !selection.webDomainTokens.isEmpty
    }

    // MARK: - Authorization

    /// Requests Family Controls authorization for the individual using this device.
    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            print("Family Controls authorization failed: \(error)")
        }
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }

    func refreshAuthorization() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }

    // MARK: - Shielding

    /// Turn blocking ON: write the shield restrictions and start 24/7 monitoring.
    func startBlocking() {
        SharedStore.shared.selection = selection
        applyShield()
        startMonitoring()
        isBlocking = true
        SharedStore.shared.blockingEnabled = true
    }

    /// Turn blocking OFF: clear the shield and stop monitoring.
    func stopBlocking() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        store.shield.webDomainCategories = nil
        center.stopMonitoring([.daily])
        isBlocking = false
        SharedStore.shared.blockingEnabled = false
    }

    /// Writes the current selection into the ManagedSettingsStore. Also called by the
    /// DeviceActivityMonitor extension on each interval start to re-assert the block.
    func applyShield() {
        let current = SharedStore.shared.selection

        store.shield.applications = current.applicationTokens.isEmpty ? nil : current.applicationTokens
        store.shield.applicationCategories = current.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(current.categoryTokens)
        store.shield.webDomains = current.webDomainTokens.isEmpty ? nil : current.webDomainTokens
        store.shield.webDomainCategories = current.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(current.categoryTokens)
    }

    // MARK: - Monitoring schedule

    /// A schedule that covers the whole day and repeats, so the monitor extension
    /// gets an `intervalDidStart` callback it can use to keep the shield asserted.
    private func startMonitoring() {
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )
        do {
            center.stopMonitoring([.daily])
            try center.startMonitoring(.daily, during: schedule)
        } catch {
            print("Failed to start DeviceActivity monitoring: \(error)")
        }
    }
}
