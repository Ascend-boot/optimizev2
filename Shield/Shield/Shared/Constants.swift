import Foundation
import ManagedSettings
import DeviceActivity

/// Shared constants used by both the main app and the DeviceActivityMonitor extension.
enum ShieldConstants {

    /// App Group identifier. This MUST match the App Group you create in
    /// Signing & Capabilities for BOTH the app target and the extension target.
    /// Change `com.yourname.shield` to your own reverse-DNS bundle prefix.
    static let appGroupID = "group.com.yourname.shield"

    /// Keys used inside the shared App Group UserDefaults.
    enum Keys {
        static let selection = "shield.selection"        // encoded FamilyActivitySelection
        static let blockingEnabled = "shield.blockingEnabled"
    }
}

extension ManagedSettingsStore.Name {
    /// A named ManagedSettingsStore so the app and the extension write to the same store.
    static let shield = Self("ShieldStore")
}

extension DeviceActivityName {
    /// The 24/7 monitoring schedule identifier.
    static let daily = Self("shield.daily")
}

extension DeviceActivityEvent.Name {
    static let always = Self("shield.always")
}
