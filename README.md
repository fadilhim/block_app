# block_app

Android app blocking for Flutter.

A foreground service watches the foreground app and covers blocked apps with an
overlay drawn by the plugin, driven by one declarative policy. The service
enforces the policy natively, so blocking survives the host app being killed.

The plugin **reacts** to a launch, it does not prevent one. Android gives a
normal app no hook before another app starts, so a blocked app is visible for up
to one poll interval (200 ms) before the overlay lands.

## Requirements

- Android 7.0+ (`minSdk` 24)
- Flutter 3.44+
- Two special app accesses granted by the user, both checked with
  [BlockApp.checkPermissions]:
  - **Display over other apps** (`SYSTEM_ALERT_WINDOW`)
  - **Usage access** (`PACKAGE_USAGE_STATS`)

The plugin's manifest merges the permissions and declares its own foreground
service. Consuming apps do not need to declare anything.

## Install

```yaml
dependencies:
  block_app: ^0.1.0
```

## Usage

```dart
import 'package:block_app/block_app.dart';

final blockApp = BlockApp();

await blockApp.initialize();

final permissions = await blockApp.checkPermissions();
if (!permissions.allGranted) {
  await blockApp.requestOverlayPermission();
  await blockApp.requestUsageStatsPermission();
  // Wait until the user comes back, then check again.
}

await blockApp.applyPolicy(const AppPolicy.blocklist({'com.instagram.android'}));

blockApp.blockedApps.listen((event) {
  debugPrint('blocked ${event.label} at ${event.timestamp}');
});
```

### Policies

A policy is data, not a sequence of calls. Applying it persists it and starts or
stops the service to match.

```dart
// Block exactly these.
await blockApp.applyPolicy(const AppPolicy.blocklist({'com.example.app'}));

// Block everything except these. The host app itself is always allowed; the
// launcher, dialer and anything else the user must reach is the caller's job.
await blockApp.applyPolicy(AppPolicy.allowlist(ExcludedApp.defaultGooglePackages));

// Stop blocking.
await blockApp.applyPolicy(const AppPolicy.none());
```

Read it back with `getPolicy()`. Pause and resume without touching the policy
with `start()` and `stop()`.

### Listing apps

```dart
final apps = await blockApp.getInstalledApps();                    // user apps
final all = await blockApp.getInstalledApps(includeSystemApps: true);
final withIcons = await blockApp.getInstalledApps(includeIcons: true);
```

Only apps with a launcher entry are listed. The plugin declares a `<queries>`
intent for `MAIN`/`LAUNCHER` instead of `QUERY_ALL_PACKAGES`, which would be
forced on every consuming app and is a Play policy problem.

`includeIcons` reads and encodes every icon on a background thread. Turn it on
only when you render them.

### Overlay

```dart
await blockApp.initialize(
  overlayStyle: const OverlayStyle(
    title: 'Blocked',
    message: 'Finish the task you started, then come back.',
    actionLabel: 'Let me through',
    backgroundColor: Color(0xF2101010),
    textColor: Color(0xFFFFFFFF),
    iconColor: Color(0xFFE53935),
  ),
);
```

The overlay runs in its own Flutter engine started by the service, so it takes
data rather than a widget builder. `closeOverlay()` hides a visible overlay.

### Errors

Every call that can fail throws `BlockAppException`:

- `BlockAppErrorCode.unsupportedPlatform` on any platform without an
  implementation, including in tests with no fake platform.
- `BlockAppErrorCode.nativeFailure` with the native message otherwise.

## What this does not do

- **iOS.** Screen Time app limits need the Family Controls entitlement, and the
  OS draws the shield, so this overlay has no equivalent.
- **Hard blocking.** A determined user can always switch apps faster than the
  overlay. `LockTaskMode` and device-owner provisioning are the only OS-level
  guarantees, and neither ships on the Play Store for consumers.
- **Overlay over screens that opt out.** Android lets any window hide non-system
  overlays (`HIDE_NON_SYSTEM_OVERLAY_WINDOWS`). Settings sets it, so the block
  screen does not appear over Settings or any other screen that requests it. The
  block is still detected and still emits an event, only the overlay is
  suppressed. Nothing a plugin can override without system privileges.
- **Accessibility-based detection.** An `AccessibilityService` on
  `TYPE_WINDOW_STATE_CHANGED` would be instant and cheaper, but Google Play
  restricts the accessibility API to accessibility purposes, so a consumer
  blocker using it gets rejected.

## Development

Generated channel code is committed. After editing `pigeons/block_app.dart`:

```bash
dart pub global activate pigeon 30.0.4
dart pub global run pigeon --input pigeons/block_app.dart \
  --dart_out lib/src/messages.g.dart \
  --kotlin_out android/src/main/kotlin/com/block_app/messages/BlockAppMessages.kt \
  --kotlin_package com.block_app.messages
```

Checks:

```bash
dart analyze
flutter test
cd example && flutter build apk --debug
```

## License

MIT
