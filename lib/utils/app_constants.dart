import 'package:material_ui/material_ui.dart';

/// Brand colors taken from the live site, used only for native chrome.
///
/// The splash artwork is never recolored. These values style the status bar,
/// native launch background, and connection screens.
abstract final class SirajColors {
  /// `<meta name="theme-color" content="#042616">` on sirajmuslim.com.
  static const green = Color(0xFF042616);

  /// Manifest theme color.
  static const emerald = Color(0xFF087A55);

  /// Gold used by the site's primary buttons.
  static const gold = Color(0xFFE4C56A);

  /// Manifest background color.
  static const surface = Color(0xFFFAFBF8);

  static const ink = Color(0xFFF7F3E8);
}

abstract final class AppAssets {
  static const splashImage = 'assets/images/siraj_splash.png';
  static const splashVideo = 'assets/videos/siraj_splash.mp4';
  static const mark = 'assets/branding/siraj_icon.png';
}

abstract final class AppChannels {
  static const cookies = 'com.sirajmuslim.app/cookies';
}
