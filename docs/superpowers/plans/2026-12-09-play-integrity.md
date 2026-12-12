# Play Integrity implementation plan

Goal: Implement the user's classic nonce specification in the existing Android-only Pigeon template.
Architecture: static Dart facade → generated Pigeon channel → Kotlin IntegrityManager. The example obtains challenges from a Node backend; only the backend accepts or rejects Google-decoded verdicts.
User authorized direct implementation; MIT selected. Keep minSdk 24 and generated output paths. No secrets and no manual edits to generated files.

- [x] Add failing facade tests for channel arguments, returned token, error conversion and nonce validation; implement and regenerate Pigeon.
- [x] Implement Kotlin callback API and documented error mapping; replace obsolete template tests.
- [x] Test backend HTTP challenge/verification with injected decoder, including replay, expiry, package, timestamp and verdict failures; implement Express/googleapis backend.
- [x] Replace example with server/project inputs, asynchronous progress and safe errors; test inputs and flow.
- [x] Add bilingual documentation, MIT license, configuration examples and secret exclusions.
- [x] Run generation, dependency resolution, analyzer, Flutter tests, backend tests and example debug APK build; report environmental blockers accurately.

Review focus: canonical base64url and decoded nonce size; atomic one-time consumption; rejecting future timestamps and virtual verdicts; engine detach during requests; HTTP permission confined to example debug.

