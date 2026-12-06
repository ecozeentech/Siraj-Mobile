/// Product identity and startup timing for SIRAJ MUSLIM.
///
/// [versionName] mirrors `pubspec.yaml`. Signing secrets and push credentials
/// are not stored here.
abstract final class AppConfig {
  static const applicationName = 'SIRAJ MUSLIM';
  static const applicationId = 'com.sirajmuslim.app';
  static const versionName = '1.0.0';
  static const versionCode = 1;

  static final home = Uri.parse('https://sirajmuslim.com');

  /// How long video startup may take before the still artwork is used.
  static const videoInitTimeout = Duration(seconds: 4);

  /// The supplied animation is about five seconds. This is a failure watchdog,
  /// not an artificial hold.
  static const videoWatchdog = Duration(seconds: 8);

  /// How long the still artwork stays up when the video cannot play, so the
  /// launch does not flash past the approved design.
  static const splashFallbackHold = Duration(milliseconds: 800);

  /// After the splash sequence, how long to wait for the website before
  /// revealing the WebView's own loading or error state.
  static const websiteRevealTimeout = Duration(seconds: 15);

  static const userAgentToken = 'SIRAJMuslimApp/$versionName';
}
