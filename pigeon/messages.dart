import 'package:pigeon/pigeon.dart';

// This file is where you define the interface between Dart code and host
// platform code. After editing this file, run
//   dart run pigeon --input pigeon/messages.dart
// to re-generate all of the output files.
//
// If you add new platforms to your plugin, add the corresponding output
// options in the PigeonOptions below.
//
// To learn more about Pigeon, see https://pub.dev/packages/pigeon.

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'play_integrity_attest',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/dev/playintegrity/attest/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.playintegrity.attest'),
  ),
)
@HostApi()
abstract class PlayIntegrityHostApi {
  /// Requests a classic token. The backend must verify the returned token.
  @asyncCallback
  String requestIntegrityToken(String nonce, int cloudProjectNumber);
}
