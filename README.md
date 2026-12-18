# SIRAJ MUSLIM

Flutter application for Android and iOS. It plays the supplied SIRAJ splash animation, then loads [https://sirajmuslim.com](https://sirajmuslim.com) in an in-app WebView. The website is not redesigned. The Laravel session, authentication, and backend stay on the existing site.

Application id and iOS bundle id: `com.sirajmuslim.app`  
Version: `1.0.2+3` (`pubspec.yaml`)  
Display name: SIRAJ MUSLIM

## Startup

1. The native launch screen is solid `#042616` while Flutter starts. The full poster is not used as an Android 12 splash icon, because that API masks the artwork into a circle.
2. The still artwork (`assets/images/siraj_splash.png`) is shown immediately, letterboxed with `BoxFit.contain` on `#042616`. It is not cropped or stretched.
3. `assets/videos/siraj_splash.mp4` plays once, with its original audio, from start to end. The video is drawn only after the first frame so the player does not flash black.
4. If video startup fails or exceeds 4 seconds, the still artwork remains for 800ms and the sequence ends. An 8 second watchdog covers a stalled player. These are failure limits, not extra animation.
5. The WebView is created while the splash plays. The splash leaves only after the animation has finished and the site has settled, or after 15 seconds, whichever comes first. The crossfade is 280ms onto the site background `#FAFBF8`.
6. Returning from the background pauses and resumes the video if it is still playing. A completed splash does not play again in the same process.

The video in the repo is byte-identical to the supplied animation: 652×1416, H.264, AAC, 24 fps, 5.04 seconds. The still was supplied as a JPEG and stored as a PNG at the original 472×1024 pixels.

## Navigation and site policy

`https://sirajmuslim.com` and its subdomains stay in the WebView. Cleartext `http` links are upgraded to `https`. JavaScript, DOM storage, cookies, and the mobile user agent stay enabled. The user agent is the WebView default plus `SIRAJMuslimApp/1.0.2`.

These hosts also stay in the WebView so a payment or sign-in redirect can return to the SIRAJ session: PayPal, Flutterwave, Razorpay, Square, Mollie, Paddle, Lemon Squeezy, Google Pay, Google accounts, and Apple ID. Paystack and Stripe checkouts are blocked in the app. A SIRAJ Plus plan is bought with Google Play Billing on Android and StoreKit on iOS, for product ids `siraj_premium_monthly` and `siraj_premium_yearly`. The receipt is sent to the signed-in Laravel session, and premium is granted only after the server confirms it. Other websites, store listings, social profiles, `tel:`, `mailto:`, `sms:`, WhatsApp, and maps open outside the app.

Android back walks WebView history. At the first page it asks before closing. On login, registration, checkout, profile, and settings it warns that leaving may drop unsaved input. iOS uses the WebView back-forward gesture.

A lost connection before any page loads shows a branded offline screen with Retry. A failed load after a page is already visible keeps that page and shows a small notice. HTTP 4xx responses stay on the site’s own page. HTTP 5xx and certificate failures use a short in-app message. Reconnecting retries an offline failure without restarting the app.

Downloads of documents are saved on the device and can be shared. Images and audio stay in the page. File uploads use the system picker, and a capture request can use the camera. Camera, microphone, and location prompts are limited to first-party pages and the trusted payment hosts. Location is when-in-use only.

A first-party page script folds `target="_blank"` into the same document and, when `navigator.share` is missing, forwards share to the system share sheet. The script is not injected on other sites. There is no general JavaScript bridge.

## Project layout

```
lib/
  main.dart
  app.dart
  config/          app identity, timing, navigation policy
  screens/         splash, WebView, offline
  services/        playback, WebView, connectivity, downloads, permissions
  widgets/         loading and error views
  utils/           colours, URL policy, error classification
assets/images/siraj_splash.png
assets/videos/siraj_splash.mp4
assets/branding/   official icon downloaded from the live site
```

Native chrome uses emerald `#087A55`, green `#042616`, surface `#FAFBF8`, and gold `#E4C56A`. Those values match the live site theme. The launcher icon is the official mark from `https://sirajmuslim.com/icons/icon-512.png` and the maskable icon from the same host. It is not a crop of the splash poster.

## Dependencies

Resolved from `pubspec.lock` on Flutter 3.50.2 / Dart 3.14.2:

| Package | Version |
| --- | --- |
| webview_flutter | 4.14.1 |
| webview_flutter_android | 4.14.1 |
| webview_flutter_wkwebview | 3.27.2 |
| video_player | 2.14.1 |
| connectivity_plus | 7.3.2 |
| url_launcher | 6.3.3 |
| permission_handler | 13.0.2 |
| path_provider | 2.1.6 |
| share_plus | 13.3.1 |
| app_links | 7.2.2 |
| file_picker | 13.5.0 |
| image_picker | 1.2.4 |
| material_ui | 1.12.0 |
| flutter_lints (dev) | 6.0.0 |
| flutter_launcher_icons (dev) | 0.14.4 |

`permission_handler_android` requires Android `compileSdk` 37. `minSdk` is 24 and `targetSdk` is 36, both from the Flutter Gradle extension. Cleartext HTTP is disabled. App Transport Security is unchanged.

## Website notes

Public pages checked on 6 December 2026: `/`, `/login`, `/register`, and `/pricing` return 200. `/app` and `/app/quran` redirect to `/login`. Login is email and password. The homepage store badges open the Play Store and the App Store outside the app.

The site sets `siraj-muslim-session` (HttpOnly, Secure, SameSite=Lax) and `XSRF-TOKEN`. The WebView cookie store keeps that session. Third-party cookies are accepted so a payment provider can return to the same WebView.

The service worker caches the public offline Quran and adhkar shells and does not cache `/app`, auth, Livewire, webhooks, or `/api`. Android System WebView can use that worker. WKWebView service-worker support is limited, so the in-app offline Quran on iOS will not match an installed PWA. The app does not cover a page that loaded from cache with its own offline screen.

Web Push from the site’s service worker does not work reliably inside a WebView. Native push is permission-only until `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` exist. No token is invented.

`navigator.geolocation` is optional on the site (prayer times and Qibla can use a chosen city). Android prompts through the WebView geolocation callback. iOS asks for when-in-use location the first time a prayer, Qibla, events, or directory page finishes, because the current WebView plugin has no iOS geolocation callback.

Authenticated checkout, file upload, camera, downloads, and the dashboard were not exercised. No card processor is linked from the public pricing page. If a future login adds Google sign-in, Google may refuse an embedded WebView; the current login page does not offer it.

Universal links need files on the website, which this app cannot deploy:

- `https://sirajmuslim.com/.well-known/assetlinks.json` with package `com.sirajmuslim.app` and the SHA-256 of the Play upload certificate
- `https://sirajmuslim.com/.well-known/apple-app-site-association` with the Apple team id and `com.sirajmuslim.app`

Until those exist, `autoVerify` will not claim the domain. The custom scheme `sirajmuslim://` works without them. `sirajmuslim://open?url=https://sirajmuslim.com/...` opens that first-party path.

## Android signing

`dist/SIRAJ-MUSLIM-1.0.2.aab` is the Play Console upload. It includes Google Play Billing Library 9.1.0 and App Store purchases, and it is signed with the same release certificate as the first bundle:

- Owner: `CN=SIRAJ MUSLIM, OU=Mobile, O=SIRAJ MUSLIM, C=US`
- Alias: `upload`
- SHA-256: `A0:DF:AD:13:97:F1:A2:80:25:EE:CA:F7:45:A3:D3:8C:21:E3:0E:C1:C7:C8:15:5B:83:BA:14:C3:2E:5A:DD:59`
- Valid until 27 April 2054

The private key is not stored in git. An encrypted copy is `dist/siraj-upload-keystore.enc`. Decrypt it with the password that was delivered with the bundle:

```bash
openssl enc -d -aes-256-cbc -pbkdf2 \
  -in dist/siraj-upload-keystore.enc -out upload-keystore.jks
```

Keep that keystore. Every later Play upload has to be signed with the same key. `android/key.properties` and `*.jks` stay gitignored. `dist/SIRAJ-MUSLIM-1.0.2.apk` is the release-signed sideload build of this same version. `dist/SIRAJ-MUSLIM-1.0.0.apk` is the earlier debug-signed file. Play Console accepts the App Bundle, not these APKs.

## iOS archive

This environment is Linux and has no Xcode, so the iOS project was not compiled and no archive was produced. On a Mac, with a signing team selected in Xcode:

```bash
flutter pub get
flutter build ipa
```

Or open `ios/Runner.xcworkspace` and use Product → Archive. Before the archive succeeds:

1. Set the development team and a distribution certificate. The bundle id placeholder is `com.sirajmuslim.app`.
2. Enable Associated Domains for that App ID. The entitlement is already in `ios/Runner/Runner.entitlements`.
3. Add the Push Notifications capability only after an APNs key exists. It is not enabled now, because an `aps-environment` entitlement fails signing without a push profile.
4. Host the Apple App Site Association file before relying on universal links.
5. Confirm the camera, microphone, photo library, and location usage strings in `ios/Runner/Info.plist`.

Deployment target is iOS 15. The launch storyboard shows the splash PNG with aspect-fit on `#042616`.

## Checks run in this environment

| Check | Result |
| --- | --- |
| `flutter pub get` | Resolved the versions above |
| `dart format` | 30 Dart files, no changes remaining |
| `flutter analyze` | No issues found |
| `flutter test` | 20 tests passed |
| `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` (171 MB) |
| `flutter build apk --release` | Built `build/app/outputs/flutter-apk/app-release.apk` (58.7 MB), debug-signed sideload build |
| `flutter build appbundle --release` | Rebuilt 18 December 2026. `dist/SIRAJ-MUSLIM-1.0.2.aab` (60.3 MB), versionCode 3, Play Billing Library 9.1.0, release-signed |
| iOS archive | Not run. No macOS or Xcode |

`flutter analyze` reported no issues and `flutter test` passed 20 tests on 18 December 2026, on the store-billing revision. Earlier, on 10 December 2026, the same checks passed after the media-permission change. Broad photo, video, and storage permissions were removed. Uploads use the system picker, which does not need those permissions. Camera, microphone, and location stay available when the site asks for them.

Not run, because this machine has no emulator, device, or store credentials:

- Install and cold start on Android or iOS
- Splash playback on a physical screen
- Login, logout, dashboard, Quran, prayer times, Kids Deen World, SIRAJ AI, community, events, profile, and checkout inside the WebView
- File upload, camera, microphone, downloads, and payment return
- Android back and iOS swipe on a real WebView history stack
- Airplane-mode retry on a device

The unit and widget tests cover URL policy, error classification, back-button planning, download names, the offline retry screen, and splash fallback when video startup fails.
