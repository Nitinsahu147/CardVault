import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:pointycastle/export.dart';

/// Zero-knowledge end-to-end encryption helper using:
/// - PBKDF2-HMAC-SHA256 (100,000 iterations, random 16-byte salt)
/// - AES-256-GCM authenticated encryption (random 12-byte IV, 128-bit tag)
///
/// The master password never leaves the device. Cloud storage only ever sees
/// an unreadable JSON envelope containing salt, IV, and authenticated ciphertext.
class E2eeCrypto {
  static const String formatVersion = 'vaultx_e2ee_v1';
  static const int defaultIterations = 100000;
  static const int _saltLength = 16;
  static const int _ivLength = 12;
  static const int _keyLength = 32; // AES-256
  static const int _macBitLength = 128;

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
  }

  static Uint8List deriveKey(
    String password,
    Uint8List salt, {
    int iterations = defaultIterations,
  }) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, _keyLength));
    return derivator.process(Uint8List.fromList(utf8.encode(password)));
  }

  static String encryptJson(
    String plaintextJson,
    String masterPassword, {
    int iterations = defaultIterations,
  }) {
    if (masterPassword.isEmpty) {
      throw ArgumentError('Master password cannot be empty.');
    }

    final salt = _randomBytes(_saltLength);
    final iv = _randomBytes(_ivLength);
    final key = deriveKey(masterPassword, salt, iterations: iterations);

    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(KeyParameter(key), _macBitLength, iv, Uint8List(0)),
      );

    final plainBytes = Uint8List.fromList(utf8.encode(plaintextJson));
    final cipherBytes = cipher.process(plainBytes);

    final envelope = {
      'format': formatVersion,
      'kdf': 'pbkdf2-hmac-sha256',
      'iter': iterations,
      'salt': base64Encode(salt),
      'iv': base64Encode(iv),
      'cipher': base64Encode(cipherBytes),
    };

    return jsonEncode(envelope);
  }

  static String decryptJson(String envelopeJson, String masterPassword) {
    final dynamic decoded = jsonDecode(envelopeJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid encrypted backup envelope.');
    }
    if (decoded['format'] != formatVersion) {
      throw const FormatException('Unsupported backup encryption format.');
    }

    final iterations = (decoded['iter'] as int?) ?? defaultIterations;
    final salt = base64Decode(decoded['salt'] as String);
    final iv = base64Decode(decoded['iv'] as String);
    final cipherBytes = base64Decode(decoded['cipher'] as String);
    final key = deriveKey(masterPassword, salt, iterations: iterations);

    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(KeyParameter(key), _macBitLength, iv, Uint8List(0)),
      );

    try {
      final plainBytes = cipher.process(cipherBytes);
      return utf8.decode(plainBytes);
    } on InvalidCipherTextException {
      throw const FormatException(
        'Incorrect Master Password or backup file was tampered with.',
      );
    }
  }

  /// Non-blocking isolate wrapper so PBKDF2 + AES-256-GCM NEVER freezes the UI.
  static Future<String> encryptJsonAsync(
    String plaintextJson,
    String masterPassword, {
    int iterations = defaultIterations,
  }) {
    return Isolate.run(
      () => encryptJson(
        plaintextJson,
        masterPassword,
        iterations: iterations,
      ),
    );
  }

  /// Non-blocking isolate wrapper for backup decryption.
  static Future<String> decryptJsonAsync(
    String envelopeJson,
    String masterPassword,
  ) {
    return Isolate.run(() => decryptJson(envelopeJson, masterPassword));
  }
}
