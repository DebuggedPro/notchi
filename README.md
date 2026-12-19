# Notchi

A macOS notch dashboard, corner-gesture controller, and local iOS file-transfer companion (`Notchi Portal`) built with SwiftUI, AppKit, and Network.framework.

## Features

- **Hardware-Notch Dynamic Island**: Anchored flush at the top edge of the display (`Y = 0`), seamlessly joining the MacBook camera cutout. Hover or click to expand into a dashboard with Now Playing controls, audio output switcher, battery, weather, Focus status, live activities, and quick timers.
- **Corner Trackpad & Mouse Gestures**: Trigger actions from any of the four screen corners using a two-finger trackpad swipe, mouse wheel scroll, middle-click, or Option-click. Moving the pointer into a corner alone does not fire an action. Defaults include closing the current tab (top-left), closing the front window (top-right), quitting the front app normally (bottom-left), and dismissing dialogs/notifications (bottom-right), plus configurable actions including quitting a specific app. Feedback appears in the notch HUD.
- **Now Playing, Lyrics & Per-App EQ**: Integrates with Apple Music and Spotify, displays synced/plain lyrics, waveform scrubber, audio output selection, and per-app 5-band equalizer curves.
- **Notchi Portal (iOS to Mac)**: Direct peer-to-peer local network file transfer over Bonjour (`_notchi._tcp`) paired via QR code (`notchi://pair?...`). Incoming files save to `~/Downloads/Notchi Portal` with duplicate-content checks so re-sent photos are not duplicated.
- **Lock Screen Overlay & Face Unlock**: Optional custom lock screen overlay with Touch ID, password (Keychain `com.nitinkanish.notchi.lock`), and local Vision feature-print face unlock (Keychain `com.nitinkanish.notchi.face`).
- **Live Activities & System Monitors**: Battery/charging indicators, volume/brightness HUDs, AirPods status (plus optional `Notchi AirPods Mode` Shortcut trigger), Focus, weather (Open-Meteo), and local agent activity indicators.

## Repository Structure

| Path | Description |
| --- | --- |
| `Notchi.xcworkspace` | Xcode workspace tying together the macOS app, iOS companion, and shared Swift package |
| `macos/Notchi/` | macOS menu-bar and notch app (`com.nitinkanish.notchi`) |
| `ios/Portal/` | iOS `Notchi Portal` companion app (`com.nitinkanish.notchi.portal`) |
| `Shared/` | `NotchiShared` Swift package (`NotchCore` and `PortalLink`) + unit tests |
| `scripts/` | Utility scripts such as icon generation (`scripts/make-icons.py`) |

## Building & Testing

### Shared Package Tests
```bash
swift test --package-path Shared
```

### macOS App (`Notchi`)
```bash
xcodebuild -workspace Notchi.xcworkspace -scheme Notchi -configuration Debug build
```

### iOS Companion (`Notchi Portal`)
```bash
xcodebuild -workspace Notchi.xcworkspace -scheme Portal -configuration Debug -destination 'generic/platform=iOS Simulator' build
```

## Permissions & Notes

- **Accessibility**: Required for corner gestures that close tabs/windows, minimize windows, or dismiss dialogs. Quitting an app does not require Accessibility permission.
- **Local Network & Camera**: Used by `Notchi Portal` for Bonjour discovery (`_notchi._tcp`) and QR pairing (`notchi://pair?...`), and by Face Unlock on macOS.
- **AirPods Listening Mode**: macOS does not provide a public API to switch ANC/Transparency modes; Notchi saves the preference and invokes a Shortcut named `Notchi AirPods Mode` if present.
