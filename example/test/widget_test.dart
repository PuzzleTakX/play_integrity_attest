// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:play_integrity_attest_example/main.dart';

void main() {
  testWidgets('shows empty server and project fields and validates on submit', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Server URL'), findsOneWidget);
    expect(find.text('Cloud project number'), findsOneWidget);
    for (final field in tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    )) {
      expect(field.controller!.text, isEmpty);
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Check device'));
    await tester.pump();
    expect(find.text('Enter a valid HTTP or HTTPS URL.'), findsOneWidget);
    expect(
      find.text('The project number must be a positive integer.'),
      findsOneWidget,
    );
  });

  for (final accepted in [true, false]) {
    testWidgets('runs nonce, native token, verify flow (accepted: $accepted)', (
      tester,
    ) async {
      const channel =
          'dev.flutter.pigeon.play_integrity_attest.PlayIntegrityHostApi.requestIntegrityToken';
      const codec = StandardMessageCodec();
      const nonce = 'MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY';
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMessageHandler(channel, (message) async {
        expect(codec.decodeMessage(message), [nonce, 123456789012]);
        return codec.encodeMessage(['test-token']);
      });
      addTearDown(() => messenger.setMockMessageHandler(channel, null));
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        if (request.method == 'GET' && request.url.path == '/nonce') {
          return http.Response(jsonEncode({'nonce': nonce}), 200);
        }
        expect(request.method, 'POST');
        expect(request.url.path, '/verify');
        expect(jsonDecode(request.body), {'token': 'test-token'});
        return http.Response(
          jsonEncode(
            accepted ? {'ok': true} : {'ok': false, 'reason': 'VIRTUAL_DEVICE'},
          ),
          accepted ? 200 : 403,
        );
      });
      addTearDown(client.close);
      await tester.pumpWidget(MyApp(client: client));
      final inputs = find.byType(TextFormField);
      await tester.enterText(inputs.at(0), 'https://test.invalid');
      await tester.enterText(inputs.at(1), '123456789012');
      await tester.tap(find.widgetWithText(FilledButton, 'Check device'));
      await tester.pumpAndSettle();
      expect(requests, ['GET /nonce', 'POST /verify']);
      expect(
        find.textContaining(accepted ? 'ok: true' : 'reason: VIRTUAL_DEVICE'),
        findsOneWidget,
      );
    });
  }
}
