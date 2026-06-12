# Shield 🛡️

A native iOS app (Swift / SwiftUI, **iOS 16+**, no third-party libraries) that blocks
distracting apps and adult content and makes itself hard to turn off in a weak moment.

It's built to be **side-loaded onto your own iPhone via Xcode** — not the App Store.

## What it does

| Feature | How |
|---|---|
| **App blocking** | Family Controls authorization (`.individual`), `FamilyActivityPicker` to choose apps/categories, `ManagedSettingsStore` to shield them, and a `DeviceActivityMonitor` extension on a 24/7 schedule to keep the block enforced. |
| **Adult-content blocking** | `NEDNSSettingsManager` installs system-wide encrypted DNS (DNS-over-HTTPS) pointing at **CleanBrowsing Family Filter**, with an on/off status indicator. |
| **Anti-bypass (Strict Mode)** | Turning protection off requires **either** an 8-digit accountability code (shown once at setup — give it to a friend) **or** a 24-hour cooldown. Plus an onboarding checklist for the Screen Time passcode + disabling app deletion. |
| **UI** | Blocker-style onboarding (shield icon, checklist, Continue), and a home screen with protection status, a day-streak counter, and a panic button that runs a 60-second breathing exercise. |

## Project layout

```
Shield.xcodeproj
Shield/                         ← main app target
  ShieldApp.swift               app entry
  Views/                        Onboarding, Home, Breathing, Disable flow
  Managers/                     AppBlockingManager, DNSManager, StrictModeManager
  Model/                        ProtectionStore (streak, onboarding)
  Shared/                       Constants + SharedStore (also in the extension)
  Resources/                    Info.plist, Assets.xcassets
  Shield.entitlements
DeviceMonitor/                  ← DeviceActivityMonitor extension target
  DeviceActivityMonitorExtension.swift
  Info.plist
  DeviceMonitor.entitlements
```

---

## ⚠️ Read this first: you need a paid Apple Developer account

**Family Controls** and **Network Extensions / DNS Settings** are restricted
capabilities. A *free* personal Apple ID **cannot** sign them — Xcode will fail with
"capability not supported". You need the **$99/year Apple Developer Program**.

(Family Controls works with a *development* provisioning profile once you're in the
program — you do **not** need to file Apple's special distribution request just to run
it on your own device.)

---

## Step 1 — Open the project

1. On a Mac with **Xcode 15+**, open `Shield.xcodeproj`.
2. In the Project navigator, select the **Shield** project, then look at the two
   targets: **Shield** (app) and **DeviceMonitor** (the extension).

## Step 2 — Set your bundle identifiers & team

Do this for **both** targets (Shield and DeviceMonitor):

1. Select the target → **Signing & Capabilities**.
2. Set **Team** to your paid developer team.
3. Change the **Bundle Identifier** to your own reverse-DNS prefix:
   - App: `com.YOURNAME.shield`
   - Extension: `com.YOURNAME.shield.DeviceMonitor`  ← must stay **nested under** the app id.

> The defaults are `com.yourname.shield` / `com.yourname.shield.DeviceMonitor`. Replace
> `yourname` everywhere (Xcode does most of it; also update the App Group below).

## Step 3 — Toggle these Capabilities in *Signing & Capabilities*

Use the **“+ Capability”** button on each target.

### Shield (app target)
- **App Groups** → add a group named **`group.com.YOURNAME.shield`**.
- **Family Controls** (this adds the `com.apple.developer.family-controls` entitlement).
- **Network Extensions** → check **DNS Settings**
  (this adds `com.apple.developer.networking.networkextension = [dns-settings]`).

### DeviceMonitor (extension target)
- **App Groups** → select the **same** `group.com.YOURNAME.shield`.
- **Family Controls**.

> The repo already contains `Shield.entitlements` and `DeviceMonitor.entitlements`
> wired into the targets. Adding the capabilities in Xcode makes the provisioning
> profile actually grant them. If you changed `yourname`, update the App Group id in
> **both** `.entitlements` files **and** in `Shield/Shared/Constants.swift`
> (`ShieldConstants.appGroupID`) so all three match exactly.

## Step 4 — Build & install on your iPhone

1. Connect your iPhone via USB (or set up wireless debugging). Make sure it's running
   **iOS 16 or later**.
2. On the iPhone: **Settings → Privacy & Security → Developer Mode → On**, then reboot.
3. In Xcode, pick your iPhone from the run-destination dropdown (top bar).
4. Select the **Shield** scheme → press **▶︎ Run** (⌘R).
5. First launch on the device will fail to open with "Untrusted Developer". Go to
   **Settings → General → VPN & Device Management**, tap your developer profile, and
   **Trust** it. Re-run from Xcode.

## Step 5 — Use it (onboarding will walk you through this)

1. **Allow Screen Time** when prompted (Family Controls authorization).
2. **Pick Apps & Categories** to block.
3. **Enable Encrypted DNS** — iOS asks you to **Allow** adding a DNS configuration;
   approve it. Verify under **Settings → General → VPN, DNS & Device Management → DNS**.
4. **Strict Mode**: turn it on, tap **Reveal my code (once)**, write the 8-digit code
   down and **hand it to a trusted friend**. You won't be shown it again in the app.
5. **Checklist** — actually do these in iOS Settings:
   - **Screen Time passcode** held by someone else:
     *Settings → Screen Time → Lock Screen Time Settings*. Have your friend type the
     passcode so you don't know it. (This is what stops you from just disabling
     Screen Time to undo the block.)
   - **Disable deleting apps**:
     *Settings → Screen Time → Content & Privacy Restrictions → iTunes & App Store
     Purchases → Deleting Apps → Don't Allow*. (Stops you deleting Shield to bypass it.)

## How blocking stays enforced

- The app writes your selection to a shared **App Group** and applies the shield via a
  named `ManagedSettingsStore`.
- It starts a 24/7 `DeviceActivity` schedule. iOS wakes the **DeviceMonitor** extension
  on each interval, which re-reads the shared selection and re-asserts the shield —
  so blocking survives reboots and day boundaries.
- The encrypted-DNS profile uses an *on-demand* rule, so the family filter applies on
  every network you join.

## Notes, limitations & honesty

- **Simulator won't work** for the Screen Time / DNS pieces — test on a real device.
- A determined user with the device passcode can still undo most iOS-level protections;
  the Screen Time passcode held by *another person* is what makes Strict Mode meaningful.
- CleanBrowsing Family Filter DoH endpoint: `https://doh.cleanbrowsing.org/doh/family-filter/`
  (resolvers `185.228.168.168` / `185.228.169.168`). Swap these in
  `Shield/Managers/DNSManager.swift` if you prefer a different provider.
- Nothing here phones home; all state is stored locally on-device.
