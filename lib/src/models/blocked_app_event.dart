/// Emitted when a blocked app is brought to the foreground.
class BlockedAppEvent {
  const BlockedAppEvent({
    required this.packageName,
    required this.label,
    required this.timestamp,
  });

  final String packageName;

  /// The blocked app's launcher label.
  final String label;

  /// When the native side detected the launch.
  final DateTime timestamp;

  @override
  String toString() => 'BlockedAppEvent($packageName at $timestamp)';
}
