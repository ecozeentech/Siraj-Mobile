import 'package:flutter_test/flutter_test.dart';
import 'package:siraj_muslim/services/deep_link_service.dart';
import 'package:siraj_muslim/services/navigation_service.dart';
import 'package:siraj_muslim/services/splash_service.dart';
import 'package:siraj_muslim/utils/download_names.dart';

void main() {
  test('back goes through history before confirming an exit', () {
    expect(
      NavigationService.planBack(
        canGoBack: true,
        url: Uri.parse('https://sirajmuslim.com/login'),
      ).goBack,
      isTrue,
    );
    expect(
      NavigationService.planBack(
        canGoBack: false,
        url: Uri.parse('https://sirajmuslim.com/features'),
      ).prompt,
      ExitPrompt.standard,
    );
    expect(
      NavigationService.planBack(
        canGoBack: false,
        url: Uri.parse('https://sirajmuslim.com/app/settings'),
      ).prompt,
      ExitPrompt.unsavedChanges,
    );
  });

  test('deep links stay on the SIRAJ host', () {
    expect(
      DeepLinkService.normalize(Uri.parse('https://sirajmuslim.com/app/quran'))
          .toString(),
      'https://sirajmuslim.com/app/quran',
    );
    expect(
      DeepLinkService.normalize(
        Uri.parse('sirajmuslim://open?url=https://sirajmuslim.com/app/ai'),
      ).toString(),
      'https://sirajmuslim.com/app/ai',
    );
    expect(
      DeepLinkService.normalize(Uri.parse('https://example.com/phish')),
      isNull,
    );
  });

  test('download names cannot escape the download folder', () {
    expect(
      DownloadNames.fromContentDisposition(
        "attachment; filename=\"../../secret.pdf\"",
      ),
      'secret.pdf',
    );
    expect(
      DownloadNames.fromContentDisposition(
        "attachment; filename*=UTF-8''ayah%201.pdf",
      ),
      'ayah_1.pdf',
    );
    expect(DownloadNames.sanitize('..'), isEmpty);
    expect(
      DownloadNames.fromUri(Uri.parse('https://sirajmuslim.com/export')),
      'siraj-download',
    );
  });

  test(
    'splash stays until the animation and the website have both settled',
    () {
      SplashSession.completed = false;
      final splash = SplashCoordinator();
      expect(splash.reveal(), isFalse);
      splash.markSequenceDone();
      expect(splash.reveal(), isFalse);
      splash.markWebSettled();
      expect(splash.reveal(), isTrue);
      expect(SplashSession.completed, isTrue);
      expect(splash.reveal(), isFalse);
      SplashSession.completed = false;
    },
  );
}
