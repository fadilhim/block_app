/// Permission state that blocking depends on.
class BlockPermissions {
  const BlockPermissions({
    required this.canDrawOverlays,
    required this.hasUsageAccess,
  });

  /// `SYSTEM_ALERT_WINDOW`. Without it no overlay can be drawn.
  final bool canDrawOverlays;

  /// `PACKAGE_USAGE_STATS` usage access. Without it foreground detection fails.
  final bool hasUsageAccess;

  bool get allGranted => canDrawOverlays && hasUsageAccess;

  @override
  String toString() =>
      'BlockPermissions(overlay: $canDrawOverlays, usage: $hasUsageAccess)';
}
