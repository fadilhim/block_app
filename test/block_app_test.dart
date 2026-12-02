import 'package:block_app/block_app.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records calls so the facade can be tested without platform channels.
class FakePlatform implements BlockAppPlatform {
  OverlayStyle? overlayStyle;
  AppPolicy? appliedPolicy;
  AppPolicy storedPolicy = const AppPolicy.none();
  bool? includeSystemApps;
  bool? includeIcons;
  bool started = false;
  bool stopped = false;
  bool overlayClosed = false;

  @override
  Future<void> setOverlayStyle(OverlayStyle style) async =>
      overlayStyle = style;

  @override
  Future<List<AppInfo>> getInstalledApps({
    required bool includeSystemApps,
    required bool includeIcons,
  }) async {
    this.includeSystemApps = includeSystemApps;
    this.includeIcons = includeIcons;
    return const [
      AppInfo(packageName: 'com.example.one', label: 'One', isSystemApp: false),
    ];
  }

  @override
  Future<void> applyPolicy(AppPolicy policy) async {
    appliedPolicy = policy;
    storedPolicy = policy;
  }

  @override
  Future<AppPolicy> getPolicy() async => storedPolicy;

  @override
  Future<void> startBlocking() async => started = true;

  @override
  Future<void> stopBlocking() async => stopped = true;

  @override
  Future<BlockPermissions> checkPermissions() async =>
      const BlockPermissions(canDrawOverlays: false, hasUsageAccess: true);

  @override
  Future<bool> requestOverlayPermission() async => true;

  @override
  Future<bool> requestUsageStatsPermission() async => false;

  @override
  Future<void> closeOverlay() async => overlayClosed = true;

  @override
  Stream<BlockedAppEvent> get blockedApps => Stream.value(
    BlockedAppEvent(
      packageName: 'com.example.one',
      label: 'One',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1),
    ),
  );
}

void main() {
  late FakePlatform platform;
  late BlockApp blockApp;

  setUp(() {
    platform = FakePlatform();
    blockApp = BlockApp(platform: platform);
  });

  test('initialize persists the overlay style', () async {
    const style = OverlayStyle(title: 'Blocked', actionLabel: 'Let me in');
    await blockApp.initialize(overlayStyle: style);
    expect(platform.overlayStyle?.title, 'Blocked');
    expect(platform.overlayStyle?.actionLabel, 'Let me in');
  });

  test('getInstalledApps forwards the flags', () async {
    final apps = await blockApp.getInstalledApps(
      includeSystemApps: true,
      includeIcons: true,
    );
    expect(apps.single.packageName, 'com.example.one');
    expect(platform.includeSystemApps, isTrue);
    expect(platform.includeIcons, isTrue);
  });

  test('applyPolicy and getPolicy round-trip', () async {
    const policy = AppPolicy.blocklist({'com.example.two'});
    await blockApp.applyPolicy(policy);
    expect(await blockApp.getPolicy(), policy);
  });

  test('start, stop and closeOverlay reach the platform', () async {
    await blockApp.start();
    await blockApp.stop();
    await blockApp.closeOverlay();
    expect(platform.started, isTrue);
    expect(platform.stopped, isTrue);
    expect(platform.overlayClosed, isTrue);
  });

  test('checkPermissions exposes the combined state', () async {
    final permissions = await blockApp.checkPermissions();
    expect(permissions.allGranted, isFalse);
  });

  test('blockedApps forwards events', () async {
    final event = await blockApp.blockedApps.first;
    expect(event.packageName, 'com.example.one');
    expect(event.label, 'One');
  });
}
