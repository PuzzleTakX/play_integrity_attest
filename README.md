# play_integrity_attest

Android-only Flutter plugin for **classic Google Play Integrity** requests with a
server-issued nonce. Returns an opaque token through a typed Pigeon bridge.
The server sample verifies it with Google and applies an explicit device policy.

**Status:** 0.0.1, local implementation; not yet published or validated against a
real Play-installed application. Package: `play_integrity_attest`; Android namespace:
`dev.playintegrity.attest`. License: MIT.

Repository: https://github.com/PuzzleTakX/play_integrity_attest

## نصب و استفاده / Installation and usage

Requirements: Flutter 3.50+, Dart 3.14+, Android API 24+, official Google Play Store
and Google Play services, Internet access. The plugin keeps the template minSdk 24.

After publication, add this dependency to your app:

```yaml
dependencies:
  play_integrity_attest: ^0.0.1
```

```dart
import 'package:play_integrity_attest/play_integrity_attest.dart';

Future<String> requestToken(String serverNonce, int projectNumber) async {
  try {
    return await PlayIntegrity.requestIntegrityToken(
      nonce: serverNonce,
      cloudProjectNumber: projectNumber,
    );
  } on PlayIntegrityException catch (error) {
    // Handle error.code; do not log the token or decoded payload.
    rethrow;
  }
}
```

Get a fresh nonce from `GET /nonce`, request a token, then send only
`{"token": token}` to `POST /verify` over HTTPS. See [example](example/lib/main.dart)
and [server instructions](server_example/README.md). Never ship a service-account
JSON key in Flutter assets or place it in this repository. A cloud project **number**
is public configuration, not the service-account key or project ID.

## توضیح فارسی

این پلاگین فقط توکن می‌گیرد؛ واقعی بودن دستگاه را داخل اپ اعلام نمی‌کند.
اپ nonce تازه را از سرور می‌گیرد، آن را به Google Play می‌دهد و توکن دریافتی را
برای تأیید به سرور می‌فرستد. تصمیم داخل اپ قابل دستکاری است؛ عملیات حساس باید
فقط پس از تأیید در همان سرور مجاز شود. هیچ تشخیصی تضمین صددرصد ندارد.

nonce باید base64url بدون `=`، فاصله یا خط جدید، بین ۱۶ تا ۵۰۰ کاراکتر و با حداقل
۱۶ بایت دادهٔ رمزگشایی‌شده باشد. مقدار صادرشده توسط سرور نمونه ۳۲ بایت تصادفی است.
ورودی نامعتبر `ArgumentError` می‌دهد؛ خطای اندروید به `PlayIntegrityException`
با `code` و `message` تبدیل می‌شود. در هر تلاش دوباره، nonce تازه دریافت کنید.

## Google Cloud / Play Console setup

1. Select the intended Google Cloud project and enable **Play Integrity API**.
2. In your app's Play Console, open **App integrity → Play Integrity API** and
   link that same Cloud project. The exact menu labels can change.
3. Configure Google-managed response decryption. Prepare an authorized service
   account for backend decoding, according to the official setup instructions.
   Keep its credential file outside the repository and restrict file permissions.
4. Set backend `PACKAGE_NAME` to the consuming app's exact Android application ID
   (not the plugin's Kotlin namespace). Set `GOOGLE_APPLICATION_CREDENTIALS` to the
   absolute server-side credential path. Synchronize the server clock.
5. Upload a properly signed build to at least **Internal testing**, add testers,
   join the test, and install through Google Play on a physical Android device.
   Enter the linked **Cloud project number** and HTTPS backend address in example UI.
6. Confirm an accepted physical-device result, then exercise rejected virtual-device
   and untrusted-device cases. Check quota and API/network configuration for failures.

در Cloud، API را فعال کنید و همان پروژه را در App integrity پلی کنسول لینک کنید.
کلید فقط روی سرور و مسیرش در متغیر محیطی قرار می‌گیرد. برای تست پذیرش واقعی، اپ
امضاشده را از Internal testing نصب کنید؛ `flutter run` یا APK نصب‌شده با adb
جایگزین تست نصب از Play نیست. ساخت debug فقط صحت کامپایل و جریان برنامه را می‌سنجد.

## Server policy and limitations

The backend decodes tokens through Google's API, then checks:

1. Known, unexpired, single-use nonce, consumed atomically before further checks.
2. Both request and app package names match `PACKAGE_NAME`.
3. Timestamp is a valid millisecond integer, no more than five minutes old and
   not in the future (keep the server clock synchronized).
4. App verdict is `PLAY_RECOGNIZED`.
5. `MEETS_VIRTUAL_INTEGRITY` is explicitly rejected; `MEETS_DEVICE_INTEGRITY` is required.

An emulator, rooted device, missing Play services, unknown app build or temporary
service failure can fail these checks. A failure is **not proof** of an emulator.
`MEETS_VIRTUAL_INTEGRITY` describes supported virtual environments; many emulators
simply return no acceptable device label. Play Console test overrides produce
synthetic results and must not be used as evidence of actual device integrity.

Classic requests are intended for occasional valuable actions, not polling or
every app startup. Quotas and network failures apply. This policy does not check
`appLicensingVerdict == LICENSED`; add that check if account entitlement is required.
`PLAY_RECOGNIZED` alone does not establish a current install source.

The sample uses a bounded in-memory Map and **one process**. In production use Redis
TTL with atomic consumption, rate limits, authentication and nonce binding to a
specific user/session/action. HTTPS and server-side authorization are required.
Returning `{ok:true}` to the UI alone does not secure another endpoint.
Keep outbound access to `playintegrity.googleapis.com` and Google's OAuth endpoints.

سرور نمونه برای آموزش است: Map با ری‌استارت پاک می‌شود و بین پردازه‌ها مشترک نیست.
در محصول واقعی Redis، محدودیت درخواست و اتصال nonce به کاربر و عملیات لازم است.
رد شدن می‌تواند از روت، مشکل سرویس یا نصب ناشناخته باشد؛ فقط به معنی امولاتور نیست.

## Errors

`PlayIntegrityException.code` is one of these classic service error names:

| Codes | Meaning / action |
| --- | --- |
| `API_NOT_AVAILABLE` | Check API setup and official Play Store availability. |
| `NETWORK_ERROR`, `GOOGLE_SERVER_UNAVAILABLE` | Check connectivity; retry later with backoff and a new nonce. |
| `PLAY_STORE_NOT_FOUND`, `PLAY_SERVICES_NOT_FOUND` | Install/enable official Google components. |
| `PLAY_STORE_VERSION_OUTDATED`, `PLAY_SERVICES_VERSION_OUTDATED` | Update Google components. |
| `PLAY_STORE_ACCOUNT_NOT_FOUND` | Sign in to the Play Store (older versions). |
| `APP_NOT_INSTALLED`, `APP_UID_MISMATCH` | Check app installation and identity. |
| `TOO_MANY_REQUESTS` | Quota/throttling; avoid repeated classic requests. |
| `CANNOT_BIND_TO_SERVICE` | Update/check the Play Store. |
| `NONCE_TOO_SHORT`, `NONCE_TOO_LONG`, `NONCE_IS_NOT_BASE64` | Check server nonce encoding and byte length. |
| `CLOUD_PROJECT_NUMBER_IS_INVALID` | Use the linked project's numeric project number. |
| `CLIENT_TRANSIENT_ERROR`, `INTERNAL_ERROR` | Retry a few times with exponential backoff. |
| `INVALID_ARGUMENT` | Native input validation failed. Dart normally rejects invalid input first. |
| `UNKNOWN` | Unexpected native error, cancelled request or detached Flutter engine. |
| `channel-error`, `null-error` | Pigeon transport/setup failure; rebuild and check plugin registration. |

## Example networking

The example's **debug manifest only** enables `usesCleartextTraffic` for local HTTP.
The plugin never changes the host app's cleartext policy. Release/profile builds
must use HTTPS. Use a server address reachable from the phone; `localhost` on a
phone means the phone itself. The UI displays only status/reason codes, never tokens.

## Development

PowerShell, from the package root:

```powershell
flutter pub get
dart run pigeon --input pigeon/messages.dart
flutter analyze
flutter test
Push-Location example
flutter test
flutter build apk --debug
Pop-Location
Push-Location server_example
npm ci
npm test
Pop-Location
```

Edit `pigeon/messages.dart`, then regenerate. Never manually edit `*.g.dart` or
`*.g.kt`. `@asyncCallback` generates the Kotlin completion callback used by Google's
asynchronous Task API. Dart calls remain `Future<String>`.

Versions checked from official sources on 2026-12-09: Play Integrity 1.6.0,
Pigeon 30.0.4, http 1.6.0, material_ui 1.13.0, Express 5.3.0, googleapis 191.0.0.

References: [Google setup](https://developer.android.com/google/play/integrity/setup),
[classic requests](https://developer.android.com/google/play/integrity/classic),
[verdicts](https://developer.android.com/google/play/integrity/verdicts),
[error codes](https://developer.android.com/google/play/integrity/reference/com/google/android/play/core/integrity/model/IntegrityErrorCode),
[library releases](https://developer.android.com/google/play/integrity/reference/com/google/android/play/core/release-notes),
[Google Maven metadata](https://dl.google.com/dl/android/maven2/com/google/android/play/integrity/maven-metadata.xml),
[Pigeon](https://pub.dev/packages/pigeon), [http](https://pub.dev/packages/http),
[material_ui](https://pub.dev/packages/material_ui),
[Express registry](https://registry.npmjs.org/express/latest),
[googleapis registry](https://registry.npmjs.org/googleapis/latest).
