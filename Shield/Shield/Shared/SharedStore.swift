import Foundation
import FamilyControls

/// A tiny wrapper over the App Group UserDefaults so the main app and the
/// DeviceActivityMonitor extension can share the user's blocking selection.
///
/// The `ManagedSettingsStore` itself is shared automatically (it is keyed by the
/// `.shield` name + the Family Controls entitlement), but the *selection* of which
/// apps to block has to be persisted somewhere both processes can read. We use the
/// App Group for that.
struct SharedStore {

    static let shared = SharedStore()

    private let defaults: UserDefaults

    private init() {
        // Falls back to .standard so the app still runs (without cross-process sharing)
        // if the App Group is mis-configured.
        defaults = UserDefaults(suiteName: ShieldConstants.appGroupID) ?? .standard
    }

    // MARK: - Selection

    var selection: FamilyActivitySelection {
        get {
            guard let data = defaults.data(forKey: ShieldConstants.Keys.selection),
                  let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
            else { return FamilyActivitySelection() }
            return decoded
        }
        nonmutating set {
            let data = try? JSONEncoder().encode(newValue)
            defaults.set(data, forKey: ShieldConstants.Keys.selection)
        }
    }

    // MARK: - Blocking flag

    var blockingEnabled: Bool {
        get { defaults.bool(forKey: ShieldConstants.Keys.blockingEnabled) }
        nonmutating set { defaults.set(newValue, forKey: ShieldConstants.Keys.blockingEnabled) }
    }
}
