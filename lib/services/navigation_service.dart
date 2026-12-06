import 'package:url_launcher/url_launcher.dart';

import '../utils/url_validator.dart';

enum ExitPrompt { standard, unsavedChanges }

class BackPlan {
  const BackPlan.history() : prompt = null;

  const BackPlan.confirm(this.prompt);

  final ExitPrompt? prompt;

  bool get goBack => prompt == null;
}

/// Android back behavior and external app launching.
abstract final class NavigationService {
  static BackPlan planBack({required bool canGoBack, required Uri? url}) {
    if (canGoBack) return const BackPlan.history();
    if (url != null && UrlValidator.isSensitivePage(url)) {
      return const BackPlan.confirm(ExitPrompt.unsavedChanges);
    }
    return const BackPlan.confirm(ExitPrompt.standard);
  }

  static Future<bool> openExternal(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } on Object {
      // Fall through to the platform default handler.
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } on Object {
      return false;
    }
  }
}
