import Foundation
import Combine

/// Persisted, app-wide state that is NOT part of the Screen Time stores:
/// onboarding progress, the protection day-streak, and the onboarding checklist.
@MainActor
final class ProtectionStore: ObservableObject {

    static let shared = ProtectionStore()

    private let defaults = UserDefaults.standard

    private enum Key {
        static let onboarded = "shield.onboarded"
        static let streakStart = "shield.streakStart"          // Date protection started
        static let checklistScreenTime = "shield.check.screenTime"
        static let checklistDeletion = "shield.check.deletion"
    }

    @Published var hasOnboarded: Bool {
        didSet { defaults.set(hasOnboarded, forKey: Key.onboarded) }
    }

    /// Checklist item: a trusted person set a Screen Time passcode.
    @Published var didSetScreenTimePasscode: Bool {
        didSet { defaults.set(didSetScreenTimePasscode, forKey: Key.checklistScreenTime) }
    }

    /// Checklist item: app deletion disabled in iOS Content & Privacy Restrictions.
    @Published var didDisableAppDeletion: Bool {
        didSet { defaults.set(didDisableAppDeletion, forKey: Key.checklistDeletion) }
    }

    private init() {
        hasOnboarded = defaults.bool(forKey: Key.onboarded)
        didSetScreenTimePasscode = defaults.bool(forKey: Key.checklistScreenTime)
        didDisableAppDeletion = defaults.bool(forKey: Key.checklistDeletion)
    }

    // MARK: - Day streak

    /// Number of whole days protection has been continuously enabled.
    var dayStreak: Int {
        guard let start = streakStart else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: start, to: Date()).day ?? 0
        return max(0, days)
    }

    var streakStart: Date? {
        get { defaults.object(forKey: Key.streakStart) as? Date }
        set { defaults.set(newValue, forKey: Key.streakStart) }
    }

    /// Begin (or keep) the streak clock running. No-op if already running.
    func beginStreakIfNeeded() {
        if streakStart == nil { streakStart = Date() }
    }

    /// Reset the streak (called when protection is turned off).
    func resetStreak() {
        streakStart = nil
    }
}
