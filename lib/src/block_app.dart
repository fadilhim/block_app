import 'models/app_info.dart';
import 'models/app_policy.dart';
import 'models/block_permissions.dart';
import 'models/blocked_app_event.dart';
import 'models/overlay_style.dart';
import 'platform/block_app_platform.dart';

/// Android app blocking for Flutter.
///
/// A foreground service watches the foreground app and covers blocked apps with
/// an overlay drawn by the plugin. The plugin cannot prevent a launch, it only
/// reacts to one, so expect detection latency rather than a hard wall.
///
/// ```dart
/// final blockApp = BlockApp();
/// await blockApp.initialize();
///
/// if (!(await blockApp.checkPermissions()).allGranted) {
///   await blockApp.requestOverlayPermission();
///   await blockApp.requestUsageStatsPermission();
/// }
///
/// await blockApp.applyPolicy(const AppPolicy.blocklist({'com.example.app'}));
/// blockApp.blockedApps.listen((event) => print('blocked ${event.label}'));
/// ```
class BlockApp {
  BlockApp({BlockAppPlatform? platform})
    : _platform = platform ?? MethodChannelBlockAppPlatform();

  final BlockAppPlatform _platform;

  /// Persists [overlayStyle] for the next blocked app. Call once at startup.
  Future<void> initialize({OverlayStyle overlayStyle = const OverlayStyle()}) =>
      _platform.setOverlayStyle(overlayStyle);

  /// Launchable apps on the device.
  ///
  /// Only apps whose launcher activity is visible to this app are returned. Apps
  /// installed for work profiles, or apps hidden by package visibility on
  /// Android 11+, are not listed. Set [includeIcons] only when you render them:
  /// icons cost a background pass over every package.
  Future<List<AppInfo>> getInstalledApps({
    bool includeSystemApps = false,
    bool includeIcons = false,
  }) => _platform.getInstalledApps(
    includeSystemApps: includeSystemApps,
    includeIcons: includeIcons,
  );

  /// Replaces the enforced policy, starting or stopping the service to match.
  Future<void> applyPolicy(AppPolicy policy) => _platform.applyPolicy(policy);

  /// The policy currently enforced natively.
  Future<AppPolicy> getPolicy() => _platform.getPolicy();

  /// Starts the blocking service without changing the policy.
  Future<void> start() => _platform.startBlocking();

  /// Stops the blocking service without changing the policy.
  Future<void> stop() => _platform.stopBlocking();

  Future<BlockPermissions> checkPermissions() => _platform.checkPermissions();

  /// Opens overlay settings. Returns whether the permission is granted after
  /// the user returns, so listen for the app coming back to the foreground.
  Future<bool> requestOverlayPermission() =>
      _platform.requestOverlayPermission();

  /// Opens usage-access settings. Returns whether access is granted after the
  /// user returns.
  Future<bool> requestUsageStatsPermission() =>
      _platform.requestUsageStatsPermission();

  /// Hides a visible overlay, for example after the user's "let me through".
  Future<void> closeOverlay() => _platform.closeOverlay();

  /// Blocked launches detected by the service.
  Stream<BlockedAppEvent> get blockedApps => _platform.blockedApps;
}
