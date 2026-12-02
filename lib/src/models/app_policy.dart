/// How a policy decides which packages are blocked.
enum PolicyMode {
  /// Block exactly the listed packages.
  blocklist,

  /// Block every launchable app except the listed packages.
  allowlist,
}

/// Declarative blocking policy, persisted and evaluated on the native side.
///
/// The plugin evaluates the policy against the foreground app, so it keeps
/// working when the Dart isolate of the host app is gone.
class AppPolicy {
  const AppPolicy._(this.mode, this.packages);

  /// Block nothing. The service stops.
  const AppPolicy.none() : this._(PolicyMode.blocklist, const <String>{});

  /// Block exactly [packages].
  const AppPolicy.blocklist(Set<String> packages)
    : this._(PolicyMode.blocklist, packages);

  /// Block everything except [packages]. Include the host app's launcher and
  /// any app the user must keep, such as the phone dialer.
  const AppPolicy.allowlist(Set<String> packages)
    : this._(PolicyMode.allowlist, packages);

  final PolicyMode mode;

  /// The block list or the allow list, depending on [mode].
  final Set<String> packages;

  /// Whether [packageName] is blocked under this policy.
  bool blocks(String packageName) => switch (mode) {
    PolicyMode.blocklist => packages.contains(packageName),
    PolicyMode.allowlist => !packages.contains(packageName),
  };

  /// True when this policy can never block anything, so the service is idle.
  bool get isEmpty => mode == PolicyMode.blocklist && packages.isEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPolicy &&
          other.mode == mode &&
          other.packages.length == packages.length &&
          other.packages.containsAll(packages);

  @override
  int get hashCode => Object.hash(mode, Object.hashAllUnordered(packages));

  @override
  String toString() => 'AppPolicy(${mode.name}, ${packages.length} packages)';
}
