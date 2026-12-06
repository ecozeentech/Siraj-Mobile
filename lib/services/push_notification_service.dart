import 'permission_service.dart';

/// Push-notification boundary.
///
/// Permission requests work today. Delivering remote messages needs a Firebase
/// Android config (`android/app/google-services.json`) and an Apple push key,
/// which are not in this repository and must not be invented. When those files
/// are added, register the device token from [registerIfConfigured].
class PushNotificationService {
  PushNotificationService(this._permissions);

  final PermissionService _permissions;

  Future<NotificationAccess> status() => _permissions.notificationStatus();

  Future<NotificationAccess> requestPermission() {
    return _permissions.requestNotifications();
  }

  /// Returns null until push credentials are supplied to the project.
  /// The method does not contact a push service and does not log a token.
  Future<String?> registerIfConfigured() async {
    final access = await requestPermission();
    if (access != NotificationAccess.granted) return null;
    return null;
  }
}
