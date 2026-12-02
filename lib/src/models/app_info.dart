import 'dart:typed_data';

/// A launchable app installed on the device.
class AppInfo {
  const AppInfo({
    required this.packageName,
    required this.label,
    required this.isSystemApp,
    this.icon,
  });

  final String packageName;

  /// The label the launcher shows, resolved from the app's own resources.
  final String label;

  final bool isSystemApp;

  /// PNG bytes of the launcher icon, or null when icons were not requested.
  final Uint8List? icon;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppInfo && other.packageName == packageName;

  @override
  int get hashCode => packageName.hashCode;

  @override
  String toString() => 'AppInfo($packageName, $label)';
}
