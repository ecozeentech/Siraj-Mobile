/// Remembers that the splash already played for this process.
///
/// A cold start shows the animation. Returning from the background does not.
abstract final class SplashSession {
  static bool completed = false;
}

/// Decides when the splash may leave the screen.
///
/// The animation must finish, and the website must have settled or the reveal
/// timeout must have fired. The timeout is applied by the caller.
class SplashCoordinator {
  bool sequenceDone = false;
  bool webSettled = false;
  bool revealed = false;

  bool get canReveal => !revealed && sequenceDone && webSettled;

  void markSequenceDone() {
    sequenceDone = true;
  }

  void markWebSettled() {
    webSettled = true;
  }

  /// Marks the splash finished for this process when both gates are open.
  bool reveal() {
    if (!canReveal) return false;
    revealed = true;
    SplashSession.completed = true;
    return true;
  }
}
