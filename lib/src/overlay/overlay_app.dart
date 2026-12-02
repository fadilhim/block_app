import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Channel the blocking service uses to drive the overlay engine.
const MethodChannel overlayChannel = MethodChannel('com.block_app/overlay');

/// Root widget of the overlay engine.
///
/// The service adds the engine's view to the window only while an overlay is
/// needed, and tells this widget what to draw over [overlayChannel].
class BlockOverlayApp extends StatefulWidget {
  const BlockOverlayApp({super.key});

  @override
  State<BlockOverlayApp> createState() => _BlockOverlayAppState();
}

class _BlockOverlayAppState extends State<BlockOverlayApp> {
  OverlayContent? _content;

  @override
  void initState() {
    super.initState();
    overlayChannel.setMethodCallHandler(_handleCall);
    // The service can call `show` before this isolate is listening, so ask for
    // the current state once the handler is in place.
    overlayChannel.invokeMethod<void>('attached').catchError((_) {});
  }

  @override
  void dispose() {
    overlayChannel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<Object?> _handleCall(MethodCall call) async {
    switch (call.method) {
      case 'show':
        final arguments = (call.arguments as Map).cast<String, Object?>();
        setState(() => _content = OverlayContent.fromMap(arguments));
        return true;
      case 'hide':
        setState(() => _content = null);
        return true;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: content == null
          ? const ColoredBox(color: Color(0x00000000))
          : BlockedAppOverlay(
              content: content,
              onDismiss: () =>
                  overlayChannel.invokeMethod<void>('closeOverlay'),
            ),
    );
  }
}

/// Everything the overlay needs to render one blocked launch.
class OverlayContent {
  const OverlayContent({
    required this.packageName,
    required this.label,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.backgroundColor,
    required this.textColor,
    required this.iconColor,
  });

  factory OverlayContent.fromMap(Map<String, Object?> map) => OverlayContent(
    packageName: map['packageName']! as String,
    label: map['label']! as String,
    title: map['title']! as String,
    message: map['message']! as String,
    actionLabel: map['actionLabel']! as String,
    backgroundColor: Color(map['backgroundColor']! as int),
    textColor: Color(map['textColor']! as int),
    iconColor: Color(map['iconColor']! as int),
  );

  final String packageName;
  final String label;
  final String title;
  final String message;
  final String actionLabel;
  final Color backgroundColor;
  final Color textColor;
  final Color iconColor;
}

/// Full-screen, non-dismissible view of a blocked app.
class BlockedAppOverlay extends StatelessWidget {
  const BlockedAppOverlay({
    super.key,
    required this.content,
    required this.onDismiss,
  });

  final OverlayContent content;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: content.backgroundColor,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.block, color: content.iconColor, size: 72),
                  const SizedBox(height: 20),
                  Text(
                    content.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: content.textColor,
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    content.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: content.textColor.withValues(alpha: 0.75),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    content.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: content.textColor.withValues(alpha: 0.7),
                      fontSize: 14,
                      height: 1.4,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: onDismiss,
                    style: FilledButton.styleFrom(
                      backgroundColor: content.iconColor,
                      foregroundColor: content.textColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                    ),
                    child: Text(content.actionLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
