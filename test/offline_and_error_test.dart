import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siraj_muslim/screens/offline_screen.dart';
import 'package:siraj_muslim/utils/error_classifier.dart';
import 'package:siraj_muslim/widgets/error_view.dart';

void main() {
  testWidgets('offline retry does not require an app restart', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(home: OfflineScreen(onRetry: () => retries++)),
    );
    expect(find.text('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('website errors stay separate from connection errors', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ErrorView(
          failure: const PageFailure(
            kind: FailureKind.website,
            url: 'https://sirajmuslim.com/app',
          ),
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.text('SIRAJ MUSLIM could not open this page'), findsOneWidget);
    expect(find.textContaining('internet connection'), findsNothing);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });
}
