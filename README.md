<div align="center">

# LanShare PIN

Secure, PIN‑protected local network file sharing with a modern Flutter UI.

</div>

---

## Overview

LanShare PIN is a cross‑platform Flutter application that lets you safely share a folder on your machine with other devices on the same local network (LAN).

Every connection is protected with a user‑defined PIN. The app exposes a small HTTP server on your machine, advertises it over the local network using service discovery, and provides a rich UI to:

- Configure a shared folder and PIN.
- Discover nearby LanShare PIN peers.
- Connect to a peer by entering its PIN.
- Browse the remote shared folder and download files.

The goal is to make quick LAN file sharing feel simple and safe without needing USB drives, cloud storage, or configuring network drives.

---

## Main Features

- **Onboarding flow**
  - Choose a display name for your device (e.g. “My Laptop”).
  - Select a local folder to share with other devices.
  - Set a 4–8 digit security PIN, which is stored only as a SHA‑256 hash.

- **Secure PIN‑based access**
  - Remote clients must enter the correct PIN.
  - PIN is verified on the server, which returns a short‑lived random token.
  - All file operations require a valid token (Bearer token in HTTP header).

- **Local HTTP file server**
  - Built with `shelf` and `shelf_router`.
  - Exposes endpoints for:
    - `POST /auth/verifyPin` – verify PIN and return an auth token.
    - `GET /files/list` – list files/directories inside the shared folder.
    - `GET /files/download` – stream file contents to the client.
  - Protects against path traversal and ensures access stays inside your shared folder.

- **Automatic LAN discovery**
  - Uses the `nsd` package to advertise a `_lanshare._tcp` service with:
    - A unique device ID.
    - The human‑readable display name.
  - Discovers other LanShare PIN instances on the network and keeps a live list of devices.

- **Device list and status**
  - Home screen shows all discovered devices with names and status.
  - “Network Discovery Active” indicator shows when the server and discovery are running.
  - Refresh button to quickly restart discovery.

- **PIN connect screen**
  - When you select a remote device, you are taken to a connect screen.
  - Enter the remote device’s PIN to authenticate.
  - On success, a session token is stored for that device and you are redirected to the remote browser.

- **Remote file browser**
  - Navigate the remote shared folder structure (folders and files).
  - Grid layout that adapts to available width.
  - Click folders to drill down, files to trigger a download.
  - Downloads show progress feedback and success/error messages.
  - After downloading, you can:
    - Open the file directly.
    - Reveal the file in the OS file explorer (`explorer`, `open`, or `xdg-open`).

- **Settings and security**
  - Change the shared folder.
  - Update your PIN (stored only as a hash).
  - Other device and session‑related settings persisted using `shared_preferences`.

- **Modern UI and theming**
  - Custom dark theme defined in `AppTheme.darkTheme` using Google Fonts.
  - Clean card‑based layout for onboarding, home, connect, and remote browser screens.
  - Built with `flutter_riverpod` and `go_router` for state management and navigation.

---

## How It Works (High‑Level Flow)

1. **First run / onboarding**
   - The splash screen checks if onboarding has been completed with `AppKeys.isOnboarded`.
   - If not, the onboarding screen asks for:
     - Display name.
     - Shared folder path (chosen via `file_picker`).
     - Security PIN (4–8 digits).
   - The PIN is hashed with SHA‑256 and stored in `SharedPreferences`, along with:
     - `AppKeys.displayName`
     - `AppKeys.sharedFolderPath`
     - `AppKeys.pinHash`
     - `AppKeys.deviceId`

2. **Starting the local services**
   - On the home screen, `NetworkLifecycleNotifier`:
     - Starts the local HTTP server (`LocalServerService`).
     - Reads the OS‑assigned port and passes it to `DiscoveryService`.
     - `DiscoveryService` advertises the device over LAN using NSD with `_lanshare._tcp`.

3. **Discovering peer devices**
   - `DiscoveryService` listens for `_lanshare._tcp` services.
   - When a service is found:
     - The txt records are decoded to get device ID and display name.
     - If the device ID is not this device, a `DeviceModel` is created/updated.
     - The `DeviceListNotifier` keeps the list of available peers.

4. **PIN authentication**
   - Selecting a remote device opens `ConnectScreen`.
   - You enter the remote PIN; the app calls `NetworkClient.verifyPin`:
     - Sends `POST /auth/verifyPin` with the PIN.
     - On success, the server returns a token.
   - The token is stored through `SessionNotifier` for that device ID.

5. **Remote browsing & downloads**
   - `RemoteBrowserScreen` uses the token to call:
     - `GET /files/list` for the current path.
   - The server validates the token using `AuthManager` before serving file lists.
   - When you tap a file:
     - A download URL is constructed with `/files/download?path=...`.
     - The file is downloaded using `http`.
     - The app saves the file to:
       - App documents directory on mobile, or
       - A user‑selected location using `file_picker` on desktop.
   - After download, the app can open the file or reveal it in the system file explorer.

---

## Project Structure (Relevant Parts)

Some key files and directories:

- `lib/main.dart` – Flutter entry point, sets up `ProviderScope` and shared preferences.
- `lib/src/ui/app.dart` – Top‑level `LanShareApp` widget and app theme.
- `lib/src/ui/router.dart` – `go_router` configuration (splash, onboarding, home, connect, remote, settings).
- `lib/src/ui/screens/` – All UI screens:
  - `splash_screen.dart` – Decides whether to show onboarding or home.
  - `onboarding_screen.dart` – Initial setup (name, folder, PIN).
  - `home_screen.dart` – Device list and network status.
  - `connect_screen.dart` – PIN entry to connect to a device.
  - `remote_browser_screen.dart` – Remote file browser and downloads.
  - `settings_screen.dart` – Folder and PIN updates, configuration.
- `lib/src/network/` – Networking and HTTP:
  - `server_service.dart` – Local HTTP server and file endpoints.
  - `discovery_service.dart` – Service registration and discovery via NSD.
  - `network_client.dart` – Client‑side HTTP calls to other devices.
- `lib/src/security/auth_manager.dart` – Token generation and validation.
- `lib/src/models/device_model.dart` – Data model for remote/local devices.
- `lib/src/providers/` – Riverpod providers and lifecycle management.
- `lib/src/constants/keys.dart` – Persistent storage keys for `SharedPreferences`.
- `lib/src/constants/app_theme.dart` – Global dark theme configuration.

---

## Screenshots

You can keep your screenshots in an assets folder (for example `assets/screenshots`) and reference them here. Once you add the actual image files, these Markdown links will display them:

```markdown
![Onboarding](assets\screenshots\setup screen.png)
![Home – Device scaning](assets\screenshots\scaning screen.png)
![Home – Devices scanned](assets\screenshots\scan device.png)
![Connect](assets\screenshots\connect screen.png)
![Remote Browser](assets\screenshots\browsing folder.png)
```

There is also an app icon:

```markdown
![LanShare Icon](assets\screenshots\logo.png)
```

Update the paths or file names above to match the images you place under your assets folder.

---

## Getting Started (Run the App)

### Prerequisites

- Flutter SDK (version compatible with `sdk: ^3.8.1` in `pubspec.yaml`).
- A device or emulator on the same LAN for testing (desktop + another desktop/mobile).

### Install dependencies

From the project root:

```bash
flutter pub get
```

### Run on desktop (example: Windows)

```bash
flutter run -d windows
```

### Run on Android

```bash
flutter run -d android
```

### First‑time use

1. Launch the app on Device A.
2. Complete onboarding:
   - Set display name.
   - Choose a shared folder.
   - Set a PIN.
3. Launch the app on Device B (same network).
4. On Device B, wait for Device A to appear in the device list.
5. Tap Device A, enter its PIN, and connect.
6. Browse and download files from Device A’s shared folder.

---

## Development Notes

- **State management**: `flutter_riverpod` Notifiers/providers.
- **Navigation**: `go_router`.
- **Persistence**: `shared_preferences`.
- **Networking**: `http`, `shelf`, `shelf_router`, `nsd`.
- **File system & utilities**: `file_picker`, `path_provider`, `open_file`, `path`.
- **Styling**: `google_fonts` with a custom dark theme.

### Run tests

```bash
flutter test
```

### Analyze code

```bash
flutter analyze
```

You can extend this README further as the app grows (e.g. more screenshots, advanced configuration, packaging instructions).
