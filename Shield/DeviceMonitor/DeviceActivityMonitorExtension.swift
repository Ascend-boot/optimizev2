import DeviceActivity
import ManagedSettings
import FamilyControls

/// Runs in a separate process. iOS wakes it on the schedule defined by the app.
/// On each interval start we re-assert the shield from the shared selection, so
/// blocking stays enforced 24/7 even across reboots and day boundaries.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    private let store = ManagedSettingsStore(named: .shield)

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        applyShield()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // Keep enforcing across the brief daily gap between intervals.
        applyShield()
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name,
                                         activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        applyShield()
    }

    /// Reads the user's selection from the App Group and writes the shield.
    private func applyShield() {
        guard SharedStore.shared.blockingEnabled else { return }
        let selection = SharedStore.shared.selection

        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
    }
}
