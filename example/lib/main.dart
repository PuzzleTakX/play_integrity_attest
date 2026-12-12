import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:play_integrity_attest/play_integrity_attest.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.client});

  /// Optional HTTP transport; caller retains ownership when supplied.
  final http.Client? client;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Play Integrity',
    theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    home: IntegrityPage(client: client),
  );
}

class IntegrityPage extends StatefulWidget {
  const IntegrityPage({super.key, this.client});
  final http.Client? client;

  @override
  State<IntegrityPage> createState() => _IntegrityPageState();
}

class _IntegrityPageState extends State<IntegrityPage> {
  final _form = GlobalKey<FormState>();
  final _server = TextEditingController();
  final _project = TextEditingController();
  late final http.Client _client = widget.client ?? http.Client();
  bool _busy = false;
  String _status = 'Enter your server URL and Cloud project number.';

  @override
  void dispose() {
    _server.dispose();
    _project.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
  }

  Uri? _serverUri(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return uri;
  }

  void _show(String text) {
    if (mounted) setState(() => _status = text);
  }

  Map<String, dynamic> _readJson(http.Response response) {
    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic>) throw const FormatException();
    return body;
  }

  Future<void> _check() async {
    if (_busy || !_form.currentState!.validate()) return;
    final base = _server.text.trim().replaceFirst(RegExp(r'/+$'), '');
    final project = int.parse(_project.text.trim());
    setState(() {
      _busy = true;
      _status = 'Requesting a nonce from the server...';
    });
    try {
      final challengeResponse = await _client
          .get(Uri.parse('$base/nonce'))
          .timeout(const Duration(seconds: 30));
      if (challengeResponse.statusCode != 200) {
        _show('Server nonce request failed (${challengeResponse.statusCode}).');
        return;
      }
      final nonce = _readJson(challengeResponse)['nonce'];
      if (nonce is! String) throw const FormatException();
      _show('Requesting a token from Google Play...');
      final token = await PlayIntegrity.requestIntegrityToken(
        nonce: nonce,
        cloudProjectNumber: project,
      ).timeout(const Duration(minutes: 1));
      _show('Verifying the token on the server...');
      final response = await _client
          .post(
            Uri.parse('$base/verify'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'token': token}),
          )
          .timeout(const Duration(seconds: 45));
      final result = _readJson(response);
      if (response.statusCode == 200 && result['ok'] == true) {
        _show('ok: true — Device accepted by the server policy.');
      } else {
        // Only display a bounded reason code, never a response payload or token.
        final reason = result['reason'];
        final safeReason =
            reason is String && RegExp(r'^[A-Z_]{1,80}$').hasMatch(reason)
            ? reason
            : 'SERVER_ERROR';
        _show('ok: false — reason: $safeReason (${response.statusCode})');
      }
    } on PlayIntegrityException catch (error) {
      _show('Play Integrity error: ${error.code}');
    } on TimeoutException {
      _show('Request timed out. Try again to obtain a fresh nonce.');
    } on ArgumentError {
      _show('The nonce or Cloud project number is invalid.');
    } on FormatException {
      _show('The server returned an invalid or unexpected JSON response.');
    } on http.ClientException {
      _show('Cannot reach the server. Check the URL and your connection.');
    } catch (_) {
      _show(
        'Verification failed. Check your server and Google Play configuration.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Play Integrity')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Check device',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Test real verdicts using a build installed through Google Play.',
                    textDirection: TextDirection.ltr,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _server,
                    enabled: !_busy,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Server URL',
                      helperText: 'Use HTTPS in production',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => _serverUri(value ?? '') == null
                        ? 'Enter a valid HTTP or HTTPS URL.'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _project,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cloud project number',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        (int.tryParse(value?.trim() ?? '') ?? 0) <= 0
                        ? 'The project number must be a positive integer.'
                        : null,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _check,
                    child: const Text('Check device'),
                  ),
                  if (_busy) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                  ],
                  const SizedBox(height: 24),
                  Semantics(
                    liveRegion: true,
                    child: SelectableText(
                      _status,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
