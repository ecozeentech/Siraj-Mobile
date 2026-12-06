import 'package:flutter_test/flutter_test.dart';
import 'package:siraj_muslim/config/app_config.dart';

void main() {
  test('the app opens the live SIRAJ website', () {
    expect(AppConfig.home, Uri.parse('https://sirajmuslim.com'));
    expect(AppConfig.applicationName, 'SIRAJ MUSLIM');
    expect(AppConfig.applicationId, 'com.sirajmuslim.app');
  });
}
