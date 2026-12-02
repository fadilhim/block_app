import 'package:pigeon/pigeon.dart';

/// Wire contract between Dart and the Android implementation.
///
/// Run `dart run pigeon --input pigeons/block_app.dart` after editing. The
/// generated files (`lib/src/messages.g.dart`,
/// `android/src/main/kotlin/com/block_app/messages/`) are committed so
/// consumers never need pigeon.

// ---------------------------------------------------------------------------
// Payloads
// ---------------------------------------------------------------------------

/// A launchable app on the device.
class AppInfoMessage {
  AppInfoMessage({
    required this.packageName,
    required this.label,
    required this.isSystemApp,
    this.icon,
  });

  String packageName;
  String label;
  bool isSystemApp;

  /// PNG bytes of the launcher icon. Null when icons were not requested.
  Uint8List? icon;
}

/// Emitted when a blocked app is brought to the foreground.
class BlockedAppMessage {
  BlockedAppMessage({
    required this.packageName,
    required this.label,
    required this.timestampMillis,
  });

  String packageName;
  String label;
  int timestampMillis;
}

/// How the native side decides whether a package is blocked.
enum PolicyMode {
  /// Block every package in [PolicyMessage.packages], nothing else.
  blocklist,

  /// Block every launchable app except those in [PolicyMessage.packages].
  allowlist,
}

/// The blocking policy, evaluated natively so it survives app death.
class PolicyMessage {
  PolicyMessage({required this.mode, required this.packages});

  PolicyMode mode;
  List<String> packages;
}

/// Permission snapshot, checked on demand.
class PermissionsMessage {
  PermissionsMessage({
    required this.canDrawOverlays,
    required this.hasUsageAccess,
  });

  bool canDrawOverlays;
  bool hasUsageAccess;
}

/// Styling for the plugin-owned overlay, sent to the overlay engine.
class OverlayStyleMessage {
  OverlayStyleMessage({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.backgroundColor,
    required this.textColor,
    required this.iconColor,
  });

  String title;
  String message;
  String actionLabel;

  /// ARGB color value.
  int backgroundColor;
  int textColor;
  int iconColor;
}

// ---------------------------------------------------------------------------
// APIs
// ---------------------------------------------------------------------------

@HostApi()
abstract class BlockAppHostApi {
  @async
  List<AppInfoMessage> getInstalledApps(bool includeSystemApps, bool includeIcons);

  void applyPolicy(PolicyMessage policy);

  PolicyMessage getPolicy();

  void startBlocking();

  void stopBlocking();

  PermissionsMessage checkPermissions();

  /// Opens the overlay settings screen. Returns true when the permission is
  /// already granted, false when the user was sent to settings.
  bool requestOverlayPermission();

  /// Opens the usage-access settings screen. Returns true when the permission is
  /// already granted, false when the user was sent to settings.
  bool requestUsageStatsPermission();

  void setOverlayStyle(OverlayStyleMessage style);

  void closeOverlay();
}

/// Block events for the host app's isolate. The service never touches the
/// overlay engine's messenger, so listener callbacks actually arrive.
@EventChannelApi()
abstract class BlockedAppEvents {
  BlockedAppMessage onBlockedApp();
}
