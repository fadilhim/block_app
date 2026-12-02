## 0.1.0

Breaking release. The package was rewritten around a typed channel contract.
Nothing in `0.0.x` promised stability, so this is `0.1.0` rather than `0.0.2`.

**Contract**

- Dart-to-Android channels are Pigeon-generated (`pigeons/block_app.dart`), so
  the contract is a type instead of a `when (call.method)` string switch.
- Block events are a real `Stream<BlockedAppEvent>` over an event channel with
  cancellation, replacing `onBlockedAppDetected(Function(String))`. The old
  callback could never fire: the service invoked it on its own engine's
  messenger, not the host app's.
- `blockApp`, `unblockApp`, `blockAllApps`, `unblockAllApps` are replaced by one
  `AppPolicy` (`blocklist` or `allowlist`) and `applyPolicy` / `getPolicy`.
- Failures throw `BlockAppException` instead of printing and returning `false`.
  `checkPermissions` returns `BlockPermissions` instead of a `Map<String, bool>`.
- `BlockApp` is a normal class, no longer a singleton, and accepts a
  `BlockAppPlatform` for tests.
- `AppBlockConfig` and `AppModel` are replaced by `OverlayStyle` and `AppInfo`.
- `ExcludedApp.defaultGoogleApps` is kept; `defaultGooglePackages` was added.

**Android**

- The blocking service declares `foregroundServiceType="specialUse"` with the
  matching permission and property. Without it the service threw
  `MissingForegroundServiceTypeException` on Android 14+.
- The overlay runs on a plugin-owned engine started with the
  `blockAppOverlayMain` entrypoint. The old code called
  `DartEntrypoint.createDefault()`, which ran the host app's `main` a second
  time, including analytics and dependency setup.
- The overlay no longer pushes a route name the host app has to own, and
  `customOverlayBuilder` / `customOverlayRoute` are gone. Widget builders cannot
  cross isolates, so the overlay takes an `OverlayStyle`.
- Foreground detection only reads `ACTIVITY_RESUMED`, which removes the paused
  event flipping the result, and polls every 200 ms instead of 500 ms.
- An allow list blocks every package not listed, minus the host app. It does not
  try to guess the launcher: `PackageManager` resolves the HOME intent to a
  different package than the system actually shows on some builds (AOSP Settings
  declares `CATEGORY_HOME`), which silently exempted the Settings app from every
  allow list. Consumers list their launcher in the allow list.
- A dismissed overlay stays dismissed until the user leaves the blocked app,
  instead of being re-shown on the next poll.
- The overlay engine and its `FlutterView` are created once per service and
  reused. Creating a view per blocked launch left it with a zero-size surface,
  which painted a stale frame from the previous block.
- The service starts through `ContextCompat.startForegroundService`, so it does
  not crash when started from the background or a boot receiver.
- The notification channel, notification id, preferences file, and service class
  are namespaced under `com.block_app`.
- App listing declares a `<queries>` intent for launcher activities instead of
  relying on `QUERY_ALL_PACKAGES`. `getInstalledApps` lists launcher apps only.
- Icons are transferred as bytes and scaled to 96 px, and are opt-in, instead of
  base64 strings for every app on every call.
- Removed `lib/src/block_app_base.dart`, an unexported stub whose `blockApp`
  checked permissions and returned `true` without blocking anything.

**Removed**

- `build/` is no longer published. The `0.0.1` archive shipped 14 MB of it.
- `mockito`, `build_runner`, and the smoke tests that only asserted method
  signatures.

## 0.0.1

- Initial version.
- Source of record: this repository's `v0.0.1` tag. The published archive
  `block_app-0.0.1.tar.gz` is the byte-identical source, SHA256
  `4eef39f8b9b2232b7033f4080c488b4175e8f6b02fa886ef625cccf0afe8e5f1`. The
  original repository was deleted; the tree was recovered from the pub.dev
  archive with `build/` removed.
