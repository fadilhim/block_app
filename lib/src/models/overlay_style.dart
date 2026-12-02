import 'dart:ui' show Color;

/// Styling for the overlay the plugin draws over a blocked app.
///
/// The overlay runs in a dedicated Flutter engine owned by the plugin, so it
/// takes data, not builders. Widget builders cannot cross isolates.
class OverlayStyle {
  const OverlayStyle({
    this.title = 'App blocked',
    this.message = 'This app is blocked while your focus session is running.',
    this.actionLabel = 'Close',
    this.backgroundColor = const Color(0xF2101010),
    this.textColor = const Color(0xFFFFFFFF),
    this.iconColor = const Color(0xFFE53935),
  });

  /// Headline shown above the blocked app's name.
  final String title;

  /// Body copy under the blocked app's name.
  final String message;

  /// Label of the dismiss button.
  final String actionLabel;

  final Color backgroundColor;
  final Color textColor;
  final Color iconColor;
}
