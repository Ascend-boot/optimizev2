import Foundation
import Combine

/// Implements the anti-bypass "Strict Mode".
///
/// When strict mode is ON, turning protection OFF is gated behind ONE of:
///   1. An **8-digit accountability code** that was generated once during setup and
///      is meant to be given to a trusted friend (it is hidden from you afterwards).
///   2. A **24-hour cooldown**: you request a disable, then must come back after
///      24 hours to confirm. Requesting again or any tampering can restart the clock.
@MainActor
final class StrictModeManager: ObservableObject {

    static let shared = StrictModeManager()

    private let defaults = UserDefaults.standard

    private enum Key {
        static let enabled = "shield.strict.enabled"
        static let code = "shield.strict.code"
        static let codeRevealed = "shield.strict.codeRevealed"
        static let cooldownStart = "shield.strict.cooldownStart"
    }

    static let cooldownInterval: TimeInterval = 24 * 60 * 60   // 24 hours

    @Published var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Key.enabled) }
    }

    /// Whether the one-time code has already been shown to the user during setup.
    @Published private(set) var codeRevealed: Bool

    /// When the current 24h cooldown started (nil if no disable request is pending).
    @Published private(set) var cooldownStart: Date?

    private init() {
        isEnabled = defaults.bool(forKey: Key.enabled)
        codeRevealed = defaults.bool(forKey: Key.codeRevealed)
        cooldownStart = defaults.object(forKey: Key.cooldownStart) as? Date
    }

    // MARK: - Accountability code

    /// The stored 8-digit code, generating one the first time it is needed.
    private var code: String {
        if let existing = defaults.string(forKey: Key.code) { return existing }
        let generated = Self.makeCode()
        defaults.set(generated, forKey: Key.code)
        return generated
    }

    /// Returns the code exactly once (during setup), then locks it away.
    /// After this is called the code is no longer retrievable in the UI.
    func revealCodeForSetup() -> String {
        let c = code
        codeRevealed = true
        defaults.set(true, forKey: Key.codeRevealed)
        return c
    }

    /// Validates a code the user types in to unlock disabling.
    func validate(code entered: String) -> Bool {
        entered == code
    }

    private static func makeCode() -> String {
        (0..<8).map { _ in String(Int.random(in: 0...9)) }.joined()
    }

    // MARK: - 24h cooldown flow

    var isCooldownActive: Bool { cooldownStart != nil }

    /// Time remaining in the cooldown, or zero if elapsed / not started.
    var cooldownRemaining: TimeInterval {
        guard let start = cooldownStart else { return 0 }
        return max(0, Self.cooldownInterval - Date().timeIntervalSince(start))
    }

    var isCooldownComplete: Bool {
        isCooldownActive && cooldownRemaining == 0
    }

    func startCooldown() {
        let now = Date()
        cooldownStart = now
        defaults.set(now, forKey: Key.cooldownStart)
    }

    func cancelCooldown() {
        cooldownStart = nil
        defaults.removeObject(forKey: Key.cooldownStart)
    }

    /// Human-readable remaining time, e.g. "23h 41m".
    var cooldownRemainingText: String {
        let remaining = Int(cooldownRemaining)
        let hours = remaining / 3600
        let minutes = (remaining % 3600) / 60
        return "\(hours)h \(minutes)m"
    }
}
