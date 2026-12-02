import 'package:flutter/widgets.dart';

import 'overlay_app.dart';

/// Entry point of the overlay engine.
///
/// `BlockingService` starts a dedicated engine with this entrypoint, so the
/// host app's `main` never runs a second time and the overlay cannot depend on
/// the host app being alive. The pragma keeps it in the release snapshot.
@pragma('vm:entry-point')
void blockAppOverlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BlockOverlayApp());
}
