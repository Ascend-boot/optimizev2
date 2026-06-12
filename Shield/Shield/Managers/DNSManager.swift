import Foundation
import NetworkExtension

/// Configures a system-wide encrypted DNS (DNS-over-HTTPS) profile pointing at the
/// CleanBrowsing **Family Filter**, which blocks adult content network-wide.
///
/// Uses `NEDNSSettingsManager`, available on iOS 14+. With an `onDemand` rule the
/// profile stays active on every network. Requires the "Network Extensions"
/// capability (and a paid Apple Developer account).
@MainActor
final class DNSManager: ObservableObject {

    enum Status: Equatable {
        case unknown, on, off, error(String)

        var label: String {
            switch self {
            case .unknown: return "Checking…"
            case .on:      return "On"
            case .off:     return "Off"
            case .error:   return "Needs attention"
            }
        }
    }

    static let shared = DNSManager()

    @Published private(set) var status: Status = .unknown

    private let manager = NEDNSSettingsManager.shared()

    // CleanBrowsing Family Filter — DNS-over-HTTPS endpoint + its resolver IPs.
    private let dohTemplate = "https://doh.cleanbrowsing.org/doh/family-filter/"
    private let dohServers = ["185.228.168.168", "185.228.169.168"]

    private init() {}

    /// Installs (or re-installs) the encrypted DNS profile and turns it on.
    func enable() async {
        let doh = NEDNSOverHTTPSSettings(servers: dohServers)
        doh.serverURL = URL(string: dohTemplate)

        manager.dnsSettings = doh
        // Keep it active on every network connection.
        let rule = NEOnDemandRuleConnect()
        rule.interfaceTypeMatch = .any
        manager.onDemandRules = [rule]

        do {
            try await manager.saveToPreferences()
            await refreshStatus()
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    /// Removes the encrypted DNS profile.
    func disable() async {
        do {
            try await manager.removeFromPreferences()
            await refreshStatus()
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    /// Reads the current state of the profile from the system.
    func refreshStatus() async {
        do {
            try await manager.loadFromPreferences()
            status = manager.isEnabled ? .on : .off
        } catch {
            status = .off
        }
    }
}
