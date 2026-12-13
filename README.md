# play_integrity_attest

[![pub package](https://img.shields.io/pub/v/play_integrity_attest?label=pub.dev)](https://pub.dev/packages/play_integrity_attest)
[![pub points](https://img.shields.io/pub/points/play_integrity_attest)](https://pub.dev/packages/play_integrity_attest/score)
[![pub likes](https://img.shields.io/pub/likes/play_integrity_attest)](https://pub.dev/packages/play_integrity_attest)
[![Android](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)](#platform-support)
[![Flutter](https://img.shields.io/badge/Flutter-%3E%3D3.24.0-02569B?logo=flutter)](#compatibility)
[![Dart](https://img.shields.io/badge/Dart-%3E%3D3.5.0%20%3C4.0.0-0175C2?logo=dart)](#compatibility)
[![MIT license](https://img.shields.io/badge/license-MIT-blue)](https://github.com/PuzzleTakX/play_integrity_attest/blob/main/LICENSE)

Android-only Flutter plugin for **classic Google Play Integrity** requests with a
server-issued nonce. Returns an opaque token through a typed Pigeon bridge.
The server sample verifies it with Google and applies an explicit device policy.

Real-device validation with a Play-installed application is still required.
The live badges above reflect pub.dev data; scores may be unavailable until its
automated analysis completes. No score, endorsement or certification is claimed.

[Package](https://pub.dev/packages/play_integrity_attest) ·
[API reference](https://pub.dev/documentation/play_integrity_attest/latest/) ·
[Source](https://github.com/PuzzleTakX/play_integrity_attest) ·
[Issues](https://github.com/PuzzleTakX/play_integrity_attest/issues) ·
[Changelog](https://pub.dev/packages/play_integrity_attest/changelog)

## Features

- Classic integrity-token requests with a server-issued, single-use nonce.
- A small static Dart API backed by generated Pigeon channels and Kotlin.
- Local nonce validation and readable native error codes.
- An example app with configurable server URL and Cloud project number.
- A Node.js verification example with replay protection and a physical-device policy.

## Compatibility

| Component | Requirement / configuration |
| --- | --- |
| Package release | `0.0.4` |
| Flutter (consuming apps) | `>=3.24.0` |
| Dart (consuming apps) | `>=3.5.0 <4.0.0` |
| Android | API 24+ (Android 7.0+); plugin `minSdk = 24` |
| Android compile SDK | 34 in the plugin; consuming apps may use a newer SDK |
| JVM bytecode target | Java 17 |
| Android build tools | AGP 8.3.2+; Gradle/JDK versions must match your selected AGP |
| Google Play Integrity library | `com.google.android.play:integrity:1.6.0` |
| Request type | Classic API with nonce; Standard API is not implemented |
| Device services | Official Google Play Store and Google Play services; Internet required |
| Sample backend | Node.js 22+, Express and googleapis |
| Android namespace | `dev.playintegrity.attest` |
| License | MIT |

The SDK requirements above match this release's `pubspec.yaml`. Older Flutter or
Dart versions are not supported by this release. The namespace identifies the
plugin; backend `PACKAGE_NAME` must identify your **application** instead.

Verified compatibility for this release:

| Toolchain | Checks completed |
| --- | --- |
| Flutter 3.24.0 / Dart 3.5.0 | Consumer dependency resolution, analysis, four API tests and Android debug APK build |
| AGP 8.3.2 / Gradle 8.4 / Kotlin 1.9.24 / JDK 17 | Used for the Flutter 3.24 consumer APK |
| Flutter 3.50.1 / Dart 3.14.0 | Package analysis, four API tests, three example tests and Android debug APK build |
| Current example Android toolchain | Two Kotlin unit tests passed |

These are compilation and automated test checks, not real-device attestation.

## Platform support

| Platform | Supported |
| --- | --- |
| Android | Yes, API 24+ with the required Google services |
| iOS / iPadOS | No |
| Web | No |
| Windows | No |
| macOS | No |
| Linux | No |

Importing the Dart library does not add native implementations for other
platforms. Call the token API from supported Android applications only.

## Contents

- [Installation and usage](#installation-and-usage)
- [Public API](#public-api)
- [Token requests and validation](#token-requests-and-validation)
- [Google Cloud / Play Console setup](#google-cloud--play-console-setup)
- [Server policy and limitations](#server-policy-and-limitations)
- [Errors](#errors)
- [Example networking](#example-networking)
- [Development](#development)

## Installation and usage

Requirements: Flutter 3.24+, Dart 3.5+, Android API 24+, official Google Play Store
and Google Play services, Internet access. The plugin keeps the template minSdk 24.

Install from your application's directory:

```sh
flutter pub add play_integrity_attest
```

Or add this dependency to your app:

```yaml
dependencies:
  play_integrity_attest: ^0.0.4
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

## Public API

```dart
Future<String> PlayIntegrity.requestIntegrityToken({
  required String nonce,
  required int cloudProjectNumber,
});
```

| Value | Meaning |
| --- | --- |
| `nonce` | A fresh server-issued challenge, encoded as unpadded base64url |
| `cloudProjectNumber` | The positive numeric ID of the linked Google Cloud project |
| Returned `String` | Opaque integrity token to send to your backend; never a local verdict |
| `ArgumentError` | Invalid nonce or non-positive project number |
| `PlayIntegrityException` | Native/transport failure with `String code` and nullable `String message` |

The example's complete flow is `GET /nonce` → request token on Android →
`POST /verify` with `{"token": token}` → display the backend's `ok`/`reason`.
See the [server setup guide](https://github.com/PuzzleTakX/play_integrity_attest/tree/main/server_example)
for credentials, Ubuntu commands, pm2, HTTPS and response codes.

## Token requests and validation

This plugin requests tokens; it does not decide whether a device is trustworthy.
Client-side decisions can be bypassed. Authorize sensitive operations only on
your backend after verification. No attestation system provides a 100% guarantee.

Treat an integrity verdict as one security signal within a broader anti-abuse
strategy, alongside authentication, authorization, rate limiting and appropriate
application-specific risk signals. Do not use Play Integrity as your only security
control. See Google's [security considerations](https://developer.android.com/google/play/integrity/overview#security-considerations).

The nonce must be canonical, unpadded base64url with no whitespace, between 16 and
500 characters, encoding at least 16 bytes. The sample server generates 32 random
bytes per challenge. Invalid inputs throw `ArgumentError`; Android failures become
`PlayIntegrityException` with `code` and `message`. Obtain a fresh nonce for retries.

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

Keep the key on your backend only. A `flutter run` or adb-installed debug build
does not replace testing a signed application installed through Google Play.
A debug build verifies compilation and the application flow only.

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

The sample is educational: its Map is cleared on restart and is not shared across
processes. A failed check can reflect rooting, a service issue or an unknown app
build; it should not automatically be presented as an emulator diagnosis.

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

The consumer SDK minimum is separate from the maintainer toolchain. Pigeon 30.0.4
is a **development-only** dependency and needs Dart 3.12+ to regenerate channels;
consuming apps use the checked-in generated files and do not install Pigeon.
The repository's example uses `material_ui` and retains Dart 3.14 / Flutter 3.50
requirements. Use Flutter 3.50.1 / Dart 3.14 for the development commands below.

For older consuming applications, update Android build tools when necessary:
use at least AGP 8.3.2 with Gradle 8.4 and JDK 17, install Android SDK 34, and set
the app's `compileSdk` to at least 34 and `minSdk` to at least 24. Newer AGP releases may
require a newer Gradle/JDK combination. Lowering the Flutter requirement does not
remove these native build requirements.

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
