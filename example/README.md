# Play Integrity example

This repository example uses Flutter 3.50+ / Dart 3.14+ for its UI dependency.
Consuming apps can use the plugin itself with Flutter 3.24+ / Dart 3.5+.

Run `flutter pub get`, then `flutter run` for a UI/debug smoke test.
Enter your backend base URL and linked numeric Cloud project number in the UI.
The example fetches `/nonce`, obtains a classic token, posts `{token}` to `/verify`
and displays only the server's `ok`/`reason` result.

Debug builds permit local HTTP via the debug-only manifest. Release builds require
HTTPS. No server address, project number, key or token is hardcoded or persisted.

For real acceptance testing, configure your application ID and release signing,
then install the build from Google Play Internal testing on a physical device.
Use `flutter run` for UI testing and debugging only. See the [main README](../README.md).
