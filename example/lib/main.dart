import 'package:block_app/block_app.dart';
import 'package:flutter/material.dart';

void main() => runApp(const BlockAppExample());

class BlockAppExample extends StatelessWidget {
  const BlockAppExample({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'block_app example',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final BlockApp _blockApp = BlockApp();

  List<AppInfo> _apps = const [];
  final Set<String> _blocked = {};
  BlockPermissions _permissions = const BlockPermissions(
    canDrawOverlays: false,
    hasUsageAccess: false,
  );
  String? _lastBlocked;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _blockApp.blockedApps.listen((event) {
      setState(() => _lastBlocked = event.label);
    });
  }

  Future<void> _bootstrap() async {
    await _blockApp.initialize();
    final policy = await _blockApp.getPolicy();
    await _refreshPermissions();
    final apps = await _blockApp.getInstalledApps();
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _blocked
        ..clear()
        ..addAll(policy.mode == PolicyMode.blocklist ? policy.packages : const []);
      _loading = false;
    });
  }

  Future<void> _refreshPermissions() async {
    final permissions = await _blockApp.checkPermissions();
    if (!mounted) return;
    setState(() => _permissions = permissions);
  }

  Future<void> _apply() async {
    await _blockApp.applyPolicy(AppPolicy.blocklist(_blocked));
  }

  void _toggle(String packageName, bool blocked) {
    setState(() {
      if (blocked) {
        _blocked.add(packageName);
      } else {
        _blocked.remove(packageName);
      }
    });
    _apply();
  }

  Future<void> _blockEverything() async {
    // Everything except Google's apps, the usual focus-mode exception list.
    await _blockApp.applyPolicy(AppPolicy.allowlist(ExcludedApp.defaultGooglePackages));
    if (!mounted) return;
    setState(_blocked.clear);
  }

  Future<void> _stop() async {
    await _blockApp.applyPolicy(const AppPolicy.none());
    if (!mounted) return;
    setState(_blocked.clear);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('block_app example'),
        actions: [
          IconButton(
            onPressed: () => _blockApp.closeOverlay(),
            icon: const Icon(Icons.layers_clear),
            tooltip: 'Hide overlay',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator.adaptive())
          : ListView(
              children: [
                _permissionsSection(context),
                const Divider(height: 1),
                if (_lastBlocked != null)
                  ListTile(
                    leading: const Icon(Icons.block, color: Colors.red),
                    title: Text('Blocked: $_lastBlocked'),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: _blockEverything,
                          child: const Text('Block everything else'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _stop,
                          child: const Text('Stop blocking'),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final app in _apps)
                  SwitchListTile(
                    title: Text(app.label),
                    subtitle: Text(app.packageName),
                    value: _blocked.contains(app.packageName),
                    onChanged: (value) => _toggle(app.packageName, value),
                  ),
              ],
            ),
    );
  }

  Widget _permissionsSection(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Draw over other apps'),
          subtitle: const Text('SYSTEM_ALERT_WINDOW'),
          value: _permissions.canDrawOverlays,
          onChanged: (_) async {
            await _blockApp.requestOverlayPermission();
            await _refreshPermissions();
          },
        ),
        SwitchListTile(
          title: const Text('Usage access'),
          subtitle: const Text('PACKAGE_USAGE_STATS'),
          value: _permissions.hasUsageAccess,
          onChanged: (_) async {
            await _blockApp.requestUsageStatsPermission();
            await _refreshPermissions();
          },
        ),
        if (!_permissions.allGranted)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'Both grants are required. Toggle the switch, grant it in settings, '
              'then come back to this screen.',
            ),
          ),
      ],
    );
  }
}
