# Notchi

**Notchi** is a macOS app that turns the MacBook notch into a live dashboard, adds trackpad and mouse **corner gestures** for closing tabs, windows, and apps, and pairs with the **Notchi Portal** iPhone app for direct local file transfer.

Website: [notchi-lovat.vercel.app](https://notchi-lovat.vercel.app) · Direct download: [Notchi.dmg](https://notchi-lovat.vercel.app/downloads/Notchi.dmg)

Built with SwiftUI, AppKit, and Network.framework. The Mac app's bundle identifier is `com.debuggedpro.notchi`, and the iPhone companion's is `com.debuggedpro.notchi.portal`.

## Download

| App | Download |
| --- | --- |
| **Notchi for macOS** | [⬇ Notchi.dmg (v0.1.14, 4.0 MB)](https://notchi-lovat.vercel.app/downloads/Notchi.dmg) |
| **Notchi Portal for iPhone** | [⬇ Notchi-Portal-iOS.ipa (v0.1.1, 535 KB)](https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa) |

All releases: [github.com/DebuggedPro/notchi/releases/latest](https://github.com/DebuggedPro/notchi/releases/latest)

### Install Notchi on the Mac

1. Download `Notchi.dmg` from [notchi-lovat.vercel.app/downloads/Notchi.dmg](https://notchi-lovat.vercel.app/downloads/Notchi.dmg) or the [GitHub releases page](https://github.com/DebuggedPro/notchi/releases/latest).
2. Open the DMG and drag **Notchi** into your **Applications** folder, then open it.
3. **If macOS shows "Notchi" Not Opened:**
   - Click **Done** on the popup.
   - Open **System Settings → Privacy & Security**.
   - Scroll to the bottom and click **Open Anyway** next to `"Notchi" was blocked`.
   - Click **Open** to launch Notchi. (You only need to do this once.)
4. **Alternative — Terminal command:**
   ```bash
   xattr -cr /Applications/Notchi.app
   ```
   *(Or `xattr -cr ~/Downloads/Notchi.app` if you're opening it straight from Downloads.)*
5. For corner gestures that close tabs or windows, minimize windows, or dismiss dialogs, open **Settings → Gestures → Open Accessibility Settings** and turn on **Notchi** under **Privacy & Security → Accessibility**. Quitting or hiding apps does not need this permission.
6. On first launch, a short **Welcome to Notchi** setup appears.

Requires a Mac running macOS 14 or later. The notch layout is designed for MacBooks with a hardware notch; on other displays the bar sits at the top center of the screen.

> **Why does macOS show this warning? Is Notchi safe?**
>
> macOS shows this default notice for every early-access or indie macOS app that hasn't been notarized with an Apple Developer ID yet — it does **not** mean the app is unsafe. Notchi is **100% open source** (every line of code is inspectable on GitHub), runs **100% locally on your Mac**, collects **zero telemetry**, and never uploads your files or screen data.

### Install Notchi Portal on the iPhone

1. Download `Notchi-Portal-iOS.ipa` on the Mac.
2. Install it on a connected iPhone with one of these:
   - **Xcode**: open **Window → Devices and Simulators**, select the iPhone, and drag `Notchi-Portal-iOS.ipa` onto the **Installed Apps** list.
   - **Apple Configurator**: connect the iPhone and drag `Notchi-Portal-iOS.ipa` onto it.
   - **Terminal**: `xcrun devicectl device install app --device <UDID> Notchi-Portal-iOS.ipa`
3. If iOS asks you to trust the developer, open **Settings → General → VPN & Device Management** on the iPhone and trust the developer.
4. Open **Notchi Portal** on the iPhone and scan the pairing QR code shown in **Notchi → Settings → Portal** on the Mac. Both devices should be on the same Wi-Fi network.

The `.ipa` is development-signed with the Debugged Pro team (`YLKU69SJ9T`) and only installs on the iPhones registered in that team's provisioning profile, which expires on 22 September 2027. It requires iOS 26 or later. For any other iPhone, open `Notchi.xcworkspace` in Xcode, select your own Apple ID or team for the `Portal` target, and run it on the device.

## What's New in v0.1.14

- **Clear iOS Liquid Glass** is the default finish: crystal-clear translucent glass with specular rim highlights and a top-notch silhouette. **Obsidian** mode is available in Settings.
- **20-app circular icon-ring grid** in **CPU → Live**: up to 20 running apps in a compact 5-column grid, each app logo inside a category-colored consumption ring (AI, Dev, Web, Media, Other) with RAM and uptime underneath.
- **Click-to-expand Clear Glass inspector**: click any app icon for **Switch** and **Quit App**, plus **Focus** and **Close** for each Chrome profile or app window, so you can close one Chrome profile without quitting Chrome.
- **Active AI Conversations** in the **AI** tab: current threads in Claude Code, Codex, Cursor, Ollama, ChatGPT, and Grok, with **Open ↗** jumping straight to that conversation, window, or browser tab.
- **Live · 24h · 7d runtime tracker**: icon-first app runtime with hourly and stacked category charts.
- **Luminous Switch / Quit** buttons with a pointing-hand cursor, hover glow, and per-app closing progress.
- **Zero unsolicited OS permission popups**; weather comes from Open-Meteo.

<p align="center">
  <img src="docs/images/website-hero.png" alt="Notchi website hero with the Clear iOS Liquid Glass showcase" width="900"><br>
  <em>The Notchi website hero with the Clear iOS Liquid Glass showcase.</em>
</p>

| 20-app circular icon-ring grid (CPU → Live) | Chrome profiles: Focus & Close |
| --- | --- |
| ![Notchi 20-app circular icon-ring grid](docs/images/cpu-icon-ring-grid.png) | ![Notchi Chrome profile inspector with Focus and Close](docs/images/chrome-profile-close.png) |
| Up to 20 running apps, each logo inside its live consumption ring, with grouped consumption totals. | Click Google Chrome to see each profile with its tab count and close just that profile. |

| Active AI Conversations (AI tab) | 24h runtime tracker (CPU → 24h) |
| --- | --- |
| ![Notchi Active AI Conversations](docs/images/ai-conversations.png) | ![Notchi 24h app runtime tracker](docs/images/cpu-runtime-24h.png) |
| Current conversations across local AI tools and browser AI tabs, each with **Open ↗**. | Hourly activity chart plus per-app runtime; switch to 7d for the weekly view. |

Try the interactive showcase at [notchi-lovat.vercel.app](https://notchi-lovat.vercel.app).

## Screenshots

| Collapsed notch bar | Expanded notch dashboard |
| --- | --- |
| ![Notchi collapsed notch bar](docs/screenshots/notchi-notch-collapsed.png) | ![Notchi expanded notch dashboard](docs/screenshots/notchi-notch-expanded.png) |
| The notch bar joins the MacBook camera cutout and shows the app name and battery. | Hover or click the notch to open media controls, quick timers, battery, and live activities. |

| Corner Gestures settings | Media settings |
| --- | --- |
| ![Notchi Corner Gestures settings](docs/screenshots/notchi-settings-gestures.png) | ![Notchi Media settings](docs/screenshots/notchi-settings-media.png) |
| Turn corner gestures on or off, pick trigger methods, and choose the action for each corner. | Choose the music source, the player's left button, lyrics, and the per-app equalizer. |

<p align="center">
  <img src="docs/screenshots/notchi-welcome.png" alt="Notchi welcome screen" width="320"><br>
  <em>First-launch welcome screen.</em>
</p>

## Features

### 1. Notch Bar and Expanded Dashboard
- **Joined to the hardware notch**: one black shape anchored flush with the top edge of the screen, with curved "ears" that blend into the notch.
- **Collapsed bar**: shows the app name, Mac battery, and current activity on either side of the camera cutout.
- **Open by hover or click**: hover over the notch (optional) or click it to expand; click outside to collapse.
- **Media in the notch**: current track or "Nothing Playing", output device, play/pause, and volume.
- **Status at a glance**: battery percentage, weather, and Focus.
- **Quick timers**: `+1m`, `+5m`, and `+15m` buttons start a countdown timer from the notch.
- **Live activities**: music, timers, AirPods, Portal transfers, and coding-assistant status appear as small items in the notch.
- **Lock button**: lock the screen overlay from the notch.
- **Gesture feedback**: when a corner gesture runs, the notch briefly shows which action was triggered.

### 2. Trackpad and Mouse Corner Gestures
- **Corner detection**: the pointer must be inside a screen corner. Moving the pointer into a corner does **not** trigger anything by itself.
- **Trigger methods** (each can be turned on or off):
  - Two-finger trackpad swipe or mouse scroll wheel while in a corner
  - Mouse middle-click or `⌥ Option` + left-click while in a corner
- **Adjustable**: corner zone size and swipe threshold sliders.
- **Customizable actions per corner**: Disabled, Close Current Tab (⌘W), Close Front Window, Quit Front App (Graceful), Dismiss Dialog / Notification, Quit Specific App…, Hide Front App (⌘H), Minimize Front Window, Toggle Notch Bar, and Lock Screen.
- **Safe quitting**: quitting an app is a normal quit, so the app can still ask about unsaved changes. Notchi never force-quits.
- **Reset Defaults** restores the default mapping.

| Corner | Default action |
| --- | --- |
| Top-Left | Close Current Tab (⌘W) |
| Top-Right | Close Front Window |
| Bottom-Left | Quit Front App (Graceful) |
| Bottom-Right | Dismiss Dialog / Notification |

### 3. Media Player, Lyrics, and Equalizer
- **Now Playing** from Apple Music and Spotify, with automatic source selection.
- **Player card** with artwork, scrubber, waveform, shuffle, repeat, and output selection.
- **Lyrics** with optional syllable timing.
- **Left button** on the player can be set to None, Lyrics, Output, Repeat, or Equalizer.
- **Per-app 5-band equalizer** with saved curves per app and an in-app preview. An experimental system-wide per-app route is available and off by default.
- **Motion artwork**: Ken Burns style motion on album art, with an optional local video folder.

### 4. Notchi Portal (iPhone ↔ Mac)
- **Direct local transfer** of photos, videos, and files between the iPhone and the Mac over the local network or peer-to-peer, discovered with Bonjour (`_notchi._tcp`). Nothing is uploaded to a server.
- **QR pairing**: the Mac shows a pairing code (`notchi://pair?...`) that the iPhone scans with its camera, or the link can be pasted. The Mac asks before a new phone can connect.
- **Received files** are saved to `~/Downloads/Notchi Portal`.
- **Duplicate prevention**: incoming files are checked with SHA-256, so a photo that is already in the folder is not saved again as a copy.
- **Clipboard sharing** (optional): share clipboard text and images between the iPhone and the Mac.
- **Paired devices** can be forgotten from Portal settings.

### 5. Lock Screen Overlay and Face Unlock
- **Custom lock screen overlay** with a clock and widgets.
- **Unlock** with Touch ID, a password stored as a PBKDF2-SHA256 hash in the Keychain (`com.debuggedpro.notchi.lock`), or local Face ID using the Mac camera.
- **Face data** is stored only on the Mac as a Vision feature print in the Keychain (`com.debuggedpro.notchi.face`) and can be deleted.

### 6. System Overlays and Live Activities
- **Battery**: charging, low battery, and Low Power Mode indicators with optional notifications.
- **Volume and brightness** indicators in the notch.
- **AirPods**: name and battery (best effort), plus a saved listening-mode choice that runs a Shortcut named `Notchi AirPods Mode` if you create one.
- **Weather** from Open-Meteo using an approximate location or a city you choose, and **Focus** status.
- **Clock timers** that ring, pulse, and play haptics until dismissed.
- **Coding assistants**: Claude Code and Codex activity and token counts read from local files.
- **Menu bar panel**: a glass panel with now playing, outputs, activities, Portal, equalizer, Lock, Settings, and Quit.

### 7. Settings, Search, and Diagnostics
- **Settings pages**: General, Media, Portal, Gestures, Sensory, Battery, Focus, Weather, Lock Screen, Face ID, Accessories, License, Update, and Diagnostics.
- **Settings search** jumps to the matching page.
- **Appearances**: Liquid Glass, Light, and Dark.
- **Diagnostics**: copy a diagnostics report to the clipboard.
- **Updates**: optional check against an HTTPS manifest URL you provide; no update server is contacted by default.

## Repository Structure

| Path | Description |
| --- | --- |
| `Notchi.xcworkspace` | Xcode workspace with the macOS app, the iOS companion, and the shared Swift package |
| `macos/Notchi/` | macOS menu bar and notch app (`com.debuggedpro.notchi`) |
| `ios/Portal/` | iOS **Notchi Portal** companion app (`com.debuggedpro.notchi.portal`) |
| `Shared/` | `NotchiShared` Swift package (`NotchCore` and `PortalLink`) and unit tests |
| `web/` | Next.js showcase website with interactive demos |
| `docs/screenshots/` | Screenshots used in this README |
| `docs/images/` | v0.1.14 feature visuals used in this README |
| `scripts/` | Utility scripts such as icon generation (`scripts/make-icons.py`) |

## Showcase Website

The `web/` directory contains an interactive showcase website built with Next.js (App Router), TypeScript, Tailwind CSS, and Framer Motion. It features:

- Interactive live notch demo with theme switcher (Clear iOS Glass, Dark, Light), the 20-app icon-ring CPU grid with Chrome profile closing, Active AI Conversations, and the Live · 24h · 7d runtime tracker
- Corner gestures visualization
- Notchi Portal file transfer demo
- Screenshot gallery
- Download section with installation instructions

### Running the Website

```bash
cd web
npm install
npm run dev
```

Then open [http://localhost:3000](http://localhost:3000) in your browser.

### Building for Production

```bash
cd web
npm run build
npm start
```

## Building from Source

### Shared package tests
```bash
swift test --package-path Shared
```

### macOS app (Notchi)
```bash
xcodebuild -workspace Notchi.xcworkspace -scheme Notchi -configuration Release build
```

### iOS companion (Notchi Portal)
```bash
xcodebuild -workspace Notchi.xcworkspace -scheme Portal -configuration Debug -destination 'generic/platform=iOS Simulator' build
```

## Permissions and Notes

- **Accessibility**: needed for corner gestures that close tabs or windows, minimize windows, or dismiss dialogs. Quitting or hiding an app does not need it.
- **Local Network and Camera**: used by Notchi Portal for Bonjour discovery and QR pairing, and by Face Unlock on the Mac.
- **Automation**: controlling Music and Spotify playback uses Apple Events.
- **Signing**: release builds are ad-hoc signed and not notarized.
- **AirPods listening mode**: macOS has no public API to switch Transparency, Noise Cancellation, or Adaptive, so Notchi saves the choice and runs the `Notchi AirPods Mode` Shortcut if it exists.
- **Not yet verified on hardware**: AirPods battery and name, and sending files from the Mac to the iPhone.
