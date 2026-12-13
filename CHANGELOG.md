## 0.0.4

* Lower consumer requirements to Flutter 3.24.0 and Dart 3.5.0.
* Allow meta 1.15.0 to support the dependency versions pinned by older Flutter SDKs.
* Use Android build configuration compatible with AGP 8.3.2 / Kotlin 1.9.24.
* Use compileSdk 34 in the plugin for older Android build tool compatibility.
* Keep Android minSdk 24 and the existing generated Pigeon bridge.
* Document the separate modern toolchain requirements for maintainers and the example.

## 0.0.3

* Clarify that integrity verdicts are one signal in a broader anti-abuse strategy.
* Link to Google's security considerations and describe complementary controls.
* Documentation-only release; no runtime API or behavior changes.

## 0.0.2

* Expand the README with live pub.dev version, points and likes badges.
* Document Flutter, Dart, Android and backend compatibility and platform support.
* Add a public API reference, installation command and navigation links.
* No runtime API or behavior changes.

## 0.0.1

* Provide English documentation, example UI and status messages throughout.
* Publish under the name `play_integrity_attest` with Android namespace `dev.playintegrity.attest`.
* Add an Android classic Play Integrity token API through generated Pigeon channels.
* Validate server-issued, unpadded base64url nonces and expose typed platform errors.
* Add an interactive Flutter example and a Node.js server verification sample.
* Cover token/error handling, example request flow, nonce replay/expiry and verdict policy.
* Require Android API 24+, Dart 3.14 and Flutter 3.50; use the MIT license.
