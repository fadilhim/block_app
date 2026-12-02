/// Android app blocking for Flutter.
///
/// See [BlockApp] for the entry point.
library;

export 'src/block_app.dart';
export 'src/models/app_info.dart';
export 'src/models/app_policy.dart';
export 'src/models/block_app_exception.dart';
export 'src/models/block_permissions.dart';
export 'src/models/blocked_app_event.dart';
export 'src/models/excluded_app.dart';
export 'src/models/overlay_style.dart';
// Started by the native service; public only so the snapshot keeps it.
export 'src/overlay/overlay_entrypoint.dart' show blockAppOverlayMain;
export 'src/platform/block_app_platform.dart';
