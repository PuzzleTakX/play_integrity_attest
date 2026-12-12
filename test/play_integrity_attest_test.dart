import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_integrity_attest/play_integrity_attest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channelName =
      'dev.flutter.pigeon.play_integrity_attest.PlayIntegrityHostApi.requestIntegrityToken';
  const codec = StandardMessageCodec();
  const nonce = 'MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMessageHandler(channelName, null));

  test(
    'returns token and forwards nonce and project number to Pigeon',
    () async {
      messenger.setMockMessageHandler(channelName, (message) async {
        expect(codec.decodeMessage(message), [nonce, 123456789012]);
        return codec.encodeMessage(['test-integrity-token']);
      });
      expect(
        await PlayIntegrity.requestIntegrityToken(
          nonce: nonce,
          cloudProjectNumber: 123456789012,
        ),
        'test-integrity-token',
      );
    },
  );

  test('converts the native error to PlayIntegrityException', () async {
    messenger.setMockMessageHandler(
      channelName,
      (_) async =>
          codec.encodeMessage(['NETWORK_ERROR', 'Network unavailable', null]),
    );
    await expectLater(
      PlayIntegrity.requestIntegrityToken(
        nonce: nonce,
        cloudProjectNumber: 123456789012,
      ),
      throwsA(
        isA<PlayIntegrityException>()
            .having((e) => e.code, 'code', 'NETWORK_ERROR')
            .having((e) => e.message, 'message', 'Network unavailable'),
      ),
    );
  });

  test('invalid nonce is rejected before contacting native code', () async {
    messenger.setMockMessageHandler(channelName, (_) async {
      fail('Invalid nonce reached Android');
    });
    for (final invalid in [
      '',
      'short',
      'a' * 501,
      '$nonce=',
      '$nonce ',
      '$nonce+',
      'a' * 17,
      'a' * 16,
      '${'a' * 42}B',
    ]) {
      await expectLater(
        PlayIntegrity.requestIntegrityToken(
          nonce: invalid,
          cloudProjectNumber: 123456789012,
        ),
        throwsArgumentError,
      );
    }
  });

  test('non-positive project number is rejected locally', () async {
    await expectLater(
      PlayIntegrity.requestIntegrityToken(nonce: nonce, cloudProjectNumber: 0),
      throwsArgumentError,
    );
  });
}
