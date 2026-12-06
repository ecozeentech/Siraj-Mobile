import 'package:flutter_test/flutter_test.dart';
import 'package:siraj_muslim/utils/error_classifier.dart';

void main() {
  test('treats a disconnected device as offline', () {
    expect(
      ErrorClassifier.classify(
        description: 'net::ERR_INTERNET_DISCONNECTED',
        deviceOffline: true,
      ),
      FailureKind.offline,
    );
    expect(
      ErrorClassifier.classify(errorCode: -1009, deviceOffline: false),
      FailureKind.offline,
    );
  });

  test('does not call a website outage an offline phone', () {
    expect(
      ErrorClassifier.classify(
        errorTypeName: 'hostLookup',
        description: 'net::ERR_NAME_NOT_RESOLVED',
        deviceOffline: false,
      ),
      FailureKind.connection,
    );
    expect(ErrorClassifier.classify(httpStatus: 500), FailureKind.website);
    expect(ErrorClassifier.classify(httpStatus: 404), FailureKind.unknown);
  });

  test('separates certificate failures and cancelled loads', () {
    expect(
      ErrorClassifier.classify(errorTypeName: 'failedSslHandshake'),
      FailureKind.tls,
    );
    expect(
      ErrorClassifier.classify(
        description: 'net::ERR_ABORTED',
        errorCode: -999,
      ),
      FailureKind.cancelled,
    );
  });
}
