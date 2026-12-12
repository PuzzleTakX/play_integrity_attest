import 'dart:convert';

import 'package:flutter/services.dart';

import 'src/messages.g.dart';

/// Requests classic Google Play Integrity tokens on Android (API 24+).
///
/// A token is not a verdict. Send it to your trusted backend for verification.
abstract final class PlayIntegrity {
  static final _api = PlayIntegrityHostApi();

  /// Uses a fresh, server-issued, unpadded base64url [nonce].
  ///
  /// Throws [ArgumentError] for invalid arguments and [PlayIntegrityException]
  /// for platform failures. The nonce must contain at least 16 decoded bytes.
  static Future<String> requestIntegrityToken({
    required String nonce,
    required int cloudProjectNumber,
  }) async {
    if (nonce.length < 16 ||
        nonce.length > 500 ||
        !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(nonce)) {
      throw ArgumentError(
        'nonce must be 16–500 unpadded base64url characters.',
      );
    }
    try {
      final bytes = base64Url.decode(base64Url.normalize(nonce));
      if (bytes.length < 16 ||
          base64Url.encode(bytes).replaceAll('=', '') != nonce) {
        throw const FormatException('Non-canonical or too short nonce');
      }
    } on FormatException {
      throw ArgumentError('nonce must encode at least 16 bytes as base64url.');
    }
    if (cloudProjectNumber <= 0) {
      throw ArgumentError('cloudProjectNumber must be positive.');
    }
    try {
      return await _api.requestIntegrityToken(nonce, cloudProjectNumber);
    } on PlatformException catch (error) {
      throw PlayIntegrityException(error.code, error.message);
    }
  }
}

/// A platform or Play Integrity service failure. Contains no token or payload.
class PlayIntegrityException implements Exception {
  const PlayIntegrityException(this.code, this.message);

  final String code;
  final String? message;

  @override
  String toString() =>
      'PlayIntegrityException($code): ${message ?? "Unknown error"}';
}
