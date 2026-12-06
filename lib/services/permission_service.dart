import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Runtime permissions requested only when the website asks for them.
class PermissionService {
  bool _locationPrompted = false;

  Future<bool> ensureWebTypes(Set<WebViewPermissionResourceType> types) async {
    if (types.isEmpty) return false;
    final permissions = <Permission>[];
    for (final type in types) {
      if (type == WebViewPermissionResourceType.camera) {
        permissions.add(Permission.camera);
      } else if (type == WebViewPermissionResourceType.microphone) {
        permissions.add(Permission.microphone);
      } else {
        return false;
      }
    }
    return _ensure(permissions);
  }

  Future<bool> ensureLocation() => _ensure([Permission.locationWhenInUse]);

  /// iOS WKWebView does not surface a geolocation callback. Ask once when the
  /// member opens a page that can calculate prayer times or nearby events.
  Future<void> prepareLocationForWebsite() async {
    if (_locationPrompted) return;
    final status = await Permission.locationWhenInUse.status;
    if (status.isGranted || status.isLimited || status.isPermanentlyDenied) {
      _locationPrompted = true;
      return;
    }
    _locationPrompted = true;
    await Permission.locationWhenInUse.request();
  }

  Future<NotificationAccess> notificationStatus() async {
    return _mapNotification(await Permission.notification.status);
  }

  Future<NotificationAccess> requestNotifications() async {
    final status = await Permission.notification.request();
    return _mapNotification(status);
  }

  Future<bool> _ensure(List<Permission> permissions) async {
    final current = <Permission>[];
    for (final permission in permissions) {
      final status = await permission.status;
      if (status.isGranted || status.isLimited) continue;
      if (status.isPermanentlyDenied) return false;
      current.add(permission);
    }
    if (current.isEmpty) return true;
    final results = await current.request();
    return results.values.every(
      (status) => status.isGranted || status.isLimited,
    );
  }

  NotificationAccess _mapNotification(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return NotificationAccess.granted;
    }
    if (status.isPermanentlyDenied) return NotificationAccess.blocked;
    return NotificationAccess.denied;
  }
}

enum NotificationAccess { granted, denied, blocked }
