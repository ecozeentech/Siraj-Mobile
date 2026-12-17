import 'package:flutter_test/flutter_test.dart';
import 'package:siraj_muslim/utils/url_validator.dart';

void main() {
  NavigationPlan open(String raw) => UrlValidator.plan(Uri.parse(raw));

  test('keeps the SIRAJ website inside the app', () {
    final home = open('https://sirajmuslim.com/');
    expect(home.disposition, LinkDisposition.inApp);
    expect(home.rewritten, isFalse);

    final app = open('https://www.sirajmuslim.com/app/quran');
    expect(app.disposition, LinkDisposition.inApp);
    expect(UrlValidator.isFirstParty(app.uri), isTrue);
  });

  test('upgrades cleartext first-party links to https', () {
    final plan = open('http://sirajmuslim.com/login');
    expect(plan.disposition, LinkDisposition.inApp);
    expect(plan.uri.scheme, 'https');
    expect(plan.rewritten, isTrue);
  });

  test('does not treat a lookalike host as SIRAJ', () {
    expect(
      UrlValidator.isFirstParty(
        Uri.parse('https://sirajmuslim.com.evil.example/'),
      ),
      isFalse,
    );
    expect(
      open('https://sirajmuslim.com.evil.example/').disposition,
      LinkDisposition.external,
    );
  });

  test('opens store, mail, phone, and WhatsApp outside the app', () {
    expect(
      open('https://play.google.com/store/search?q=SIRAJ').disposition,
      LinkDisposition.external,
    );
    expect(
      open('mailto:hello@sirajmuslim.com').disposition,
      LinkDisposition.external,
    );
    expect(open('tel:+2348000000000').disposition, LinkDisposition.external);
    expect(
      open('https://wa.me/2348000000000').disposition,
      LinkDisposition.external,
    );
    expect(
      open('whatsapp://send?text=salam').disposition,
      LinkDisposition.external,
    );
  });

  test(
    'blocks website subscription checkouts and keeps oauth in the WebView',
    () {
      expect(
        open('https://checkout.stripe.com/c/pay/cs_test').disposition,
        LinkDisposition.blocked,
      );
      expect(
        open('https://checkout.paystack.com/pay/example').disposition,
        LinkDisposition.blocked,
      );
      expect(
        open(
          'https://www.facebook.com/v18.0/dialog/oauth?client_id=1&redirect_uri=https%3A%2F%2Fsirajmuslim.com',
        ).disposition,
        LinkDisposition.inApp,
      );
      expect(
        open('https://www.facebook.com/sirajmuslim').disposition,
        LinkDisposition.external,
      );
    },
  );

  test('downloads documents and leaves Quran audio in the page', () {
    expect(
      open('https://sirajmuslim.com/files/guide.pdf').disposition,
      LinkDisposition.download,
    );
    expect(
      open('https://sirajmuslim.com/quran-audio/001.mp3').disposition,
      LinkDisposition.inApp,
    );
  });

  test('strips embedded credentials and ignores script URLs', () {
    final plan = open('https://user:secret@sirajmuslim.com/app');
    expect(plan.uri.userInfo, isEmpty);
    expect(plan.disposition, LinkDisposition.inApp);
    expect(open('javascript:alert(1)').disposition, LinkDisposition.ignore);
  });

  test('marks account and checkout pages as sensitive', () {
    expect(
      UrlValidator.isSensitivePage(Uri.parse('https://sirajmuslim.com/login')),
      isTrue,
    );
    expect(
      UrlValidator.isSensitivePage(
        Uri.parse('https://sirajmuslim.com/app/profile'),
      ),
      isTrue,
    );
    expect(
      UrlValidator.isSensitivePage(
        Uri.parse('https://sirajmuslim.com/features'),
      ),
      isFalse,
    );
    expect(
      UrlValidator.mayRequestLocation(
        Uri.parse('https://sirajmuslim.com/app/worship/prayer-times'),
      ),
      isTrue,
    );
  });
}
