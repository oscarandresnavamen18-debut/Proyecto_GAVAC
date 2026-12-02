import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const int defaultIterations = 100000;
  static const int saltLengthBytes = 16;
  static const int derivedKeyLengthBytes = 32;

  static String generateSaltBase64() {
    final random = Random.secure();
    final bytes = Uint8List(saltLengthBytes);
    for (var i = 0; i < saltLengthBytes; i++) {
      bytes[i] = random.nextInt(256);
    }
    return base64Encode(bytes);
  }

  static String hashPassword({
    required String password,
    required String saltBase64,
    int iterations = defaultIterations,
  }) {
    final salt = base64Decode(saltBase64);
    final passwordBytes = utf8.encode(password);
    final derived = _pbkdf2HmacSha256(
      password: passwordBytes,
      salt: salt,
      iterations: iterations,
      dkLen: derivedKeyLengthBytes,
    );
    return base64Encode(derived);
  }

  static bool verifyPassword({
    required String password,
    required String saltBase64,
    required String expectedHashBase64,
    int iterations = defaultIterations,
  }) {
    final computedHashBase64 = hashPassword(
      password: password,
      saltBase64: saltBase64,
      iterations: iterations,
    );
    final a = utf8.encode(computedHashBase64);
    final b = utf8.encode(expectedHashBase64);
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static Uint8List _pbkdf2HmacSha256({
    required List<int> password,
    required Uint8List salt,
    required int iterations,
    required int dkLen,
  }) {
    final hmac = Hmac(sha256, password);
    const hLen = 32;
    final numBlocks = (dkLen / hLen).ceil();
    final output = BytesBuilder();

    for (var blockIndex = 1; blockIndex <= numBlocks; blockIndex++) {
      final blockInput = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..[salt.length] = (blockIndex >> 24) & 0xff
        ..[salt.length + 1] = (blockIndex >> 16) & 0xff
        ..[salt.length + 2] = (blockIndex >> 8) & 0xff
        ..[salt.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
      final t = Uint8List.fromList(u);

      for (var iter = 1; iter < iterations; iter++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.add(t);
    }

    final full = output.toBytes();
    return Uint8List.sublistView(full, 0, dkLen);
  }
}
