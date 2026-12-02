import 'package:flutter/services.dart';

import '../messages.g.dart' as wire;
import '../models/app_info.dart';
import '../models/app_policy.dart';
import '../models/block_app_exception.dart';
import '../models/block_permissions.dart';
import '../models/blocked_app_event.dart';
import '../models/overlay_style.dart';

/// The seam between [BlockApp] and the Android implementation.
///
/// Tests implement this instead of mocking platform channels.
abstract class BlockAppPlatform {
  /// Persists the overlay style used for the next blocked app.
  Future<void> setOverlayStyle(OverlayStyle style);

  /// Launchable apps on the device.
  Future<List<AppInfo>> getInstalledApps({
    required bool includeSystemApps,
    required bool includeIcons,
  });

  /// Persists [policy] and starts or stops the blocking service to match.
  Future<void> applyPolicy(AppPolicy policy);

  /// The policy currently enforced natively.
  Future<AppPolicy> getPolicy();

  /// Starts the blocking service without changing the policy.
  Future<void> startBlocking();

  /// Stops the blocking service without changing the policy.
  Future<void> stopBlocking();

  Future<BlockPermissions> checkPermissions();

  /// Opens overlay settings and returns whether the permission is granted now.
  Future<bool> requestOverlayPermission();

  /// Opens usage-access settings and returns whether access is granted now.
  Future<bool> requestUsageStatsPermission();

  /// Hides a visible overlay.
  Future<void> closeOverlay();

  /// Blocked launches detected by the service.
  Stream<BlockedAppEvent> get blockedApps;
}

/// [BlockAppPlatform] over the Pigeon-generated Android channels.
class MethodChannelBlockAppPlatform implements BlockAppPlatform {
  MethodChannelBlockAppPlatform({wire.BlockAppHostApi? hostApi})
    : _hostApi = hostApi ?? wire.BlockAppHostApi();

  final wire.BlockAppHostApi _hostApi;

  Stream<BlockedAppEvent>? _blockedApps;

  @override
  Stream<BlockedAppEvent> get blockedApps =>
      _blockedApps ??= wire.onBlockedApp().map(_toEvent);

  @override
  Future<void> setOverlayStyle(OverlayStyle style) => _guard(
    'setOverlayStyle',
    () => _hostApi.setOverlayStyle(
      wire.OverlayStyleMessage(
        title: style.title,
        message: style.message,
        actionLabel: style.actionLabel,
        backgroundColor: style.backgroundColor.toARGB32(),
        textColor: style.textColor.toARGB32(),
        iconColor: style.iconColor.toARGB32(),
      ),
    ),
  );

  @override
  Future<List<AppInfo>> getInstalledApps({
    required bool includeSystemApps,
    required bool includeIcons,
  }) => _guard(
    'getInstalledApps',
    () async => (await _hostApi.getInstalledApps(
      includeSystemApps,
      includeIcons,
    )).map(_toAppInfo).toList(growable: false),
  );

  @override
  Future<void> applyPolicy(AppPolicy policy) => _guard(
    'applyPolicy',
    () => _hostApi.applyPolicy(
      wire.PolicyMessage(
        mode: switch (policy.mode) {
          PolicyMode.blocklist => wire.PolicyMode.blocklist,
          PolicyMode.allowlist => wire.PolicyMode.allowlist,
        },
        packages: policy.packages.toList(growable: false),
      ),
    ),
  );

  @override
  Future<AppPolicy> getPolicy() =>
      _guard('getPolicy', () async => _toPolicy(await _hostApi.getPolicy()));

  @override
  Future<void> startBlocking() =>
      _guard('startBlocking', _hostApi.startBlocking);

  @override
  Future<void> stopBlocking() => _guard('stopBlocking', _hostApi.stopBlocking);

  @override
  Future<BlockPermissions> checkPermissions() =>
      _guard('checkPermissions', () async {
        final permissions = await _hostApi.checkPermissions();
        return BlockPermissions(
          canDrawOverlays: permissions.canDrawOverlays,
          hasUsageAccess: permissions.hasUsageAccess,
        );
      });

  @override
  Future<bool> requestOverlayPermission() =>
      _guard('requestOverlayPermission', _hostApi.requestOverlayPermission);

  @override
  Future<bool> requestUsageStatsPermission() => _guard(
    'requestUsageStatsPermission',
    _hostApi.requestUsageStatsPermission,
  );

  @override
  Future<void> closeOverlay() => _guard('closeOverlay', _hostApi.closeOverlay);

  /// Runs [body] and converts platform failures into [BlockAppException].
  Future<T> _guard<T>(String action, Future<T> Function() body) async {
    try {
      return await body();
    } on MissingPluginException catch (error) {
      throw BlockAppException(
        BlockAppErrorCode.unsupportedPlatform,
        'block_app has no implementation on this platform ($action)',
        error,
      );
    } on PlatformException catch (error) {
      // Pigeon reports a channel with no handler this way.
      final unsupported = error.code == 'channel-error';
      throw BlockAppException(
        unsupported
            ? BlockAppErrorCode.unsupportedPlatform
            : BlockAppErrorCode.nativeFailure,
        unsupported
            ? 'block_app has no implementation on this platform ($action)'
            : error.message ?? 'block_app $action failed',
        error,
      );
    }
  }

  AppInfo _toAppInfo(wire.AppInfoMessage message) => AppInfo(
    packageName: message.packageName,
    label: message.label,
    isSystemApp: message.isSystemApp,
    icon: message.icon,
  );

  AppPolicy _toPolicy(wire.PolicyMessage message) {
    final packages = message.packages.toSet();
    return switch (message.mode) {
      wire.PolicyMode.blocklist => AppPolicy.blocklist(packages),
      wire.PolicyMode.allowlist => AppPolicy.allowlist(packages),
    };
  }

  BlockedAppEvent _toEvent(wire.BlockedAppMessage message) => BlockedAppEvent(
    packageName: message.packageName,
    label: message.label,
    timestamp: DateTime.fromMillisecondsSinceEpoch(message.timestampMillis),
  );
}
