# Broader SDK compatibility

Goal: lower consumer requirements to Flutter 3.24.0 / Dart 3.5.0, retaining Android API 24 and the existing generated Pigeon bridge.

- Verify a real Flutter 3.24.0 checkout without replacing the user's SDK.
- Test installation and the existing facade tests from a consumer fixture, where the plugin's development-only generator does not affect dependency resolution.
- Widen meta to include Flutter 3.24's pinned version; lower package SDK constraints.
- Use Android build configuration compatible with AGP 8.3.2/Kotlin 1.9.24 and the existing recent toolchain. Build a consumer APK with the old SDK and the example with the current SDK.
- Keep Pigeon 30.0.4 for maintainers and retain its Dart 3.12+ requirement for regeneration; do not hand-edit generated files.
- Document tested versions and the example's separate modern SDK requirement, run release checks, and publish 0.0.4 only with verified compatibility.

All temporary SDKs/consumer apps are under ignored `.compat/`. No changes to the user's global SDK or Android minSdk.

Verification: Flutter 3.24.0 (official tag 80c2e84975) / Dart 3.5.0 initially rejected the package's old SDK floor; after updating the constraints and meta range, dependency resolution, analysis and four existing API tests passed. A separate consumer APK built successfully using AGP 8.3.2, Gradle 8.4, Kotlin 1.9.24 and JDK 17 with compileSdk 34 / minSdk 24. Flutter 3.50.1 analysis, four API tests, three example tests, debug APK build and two Kotlin tests also passed. Pigeon output remains generated with the existing maintainer SDK.
