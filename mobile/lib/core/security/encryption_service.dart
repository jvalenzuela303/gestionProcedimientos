import 'dart:convert';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';

import '../errors/failures.dart';

/// AES-256-CBC encryption service for all sensitive local data.
///
/// The encryption key is generated once, stored in [FlutterSecureStorage],
/// and reloaded on subsequent app launches. Never stored in SharedPreferences
/// or any plain-text location.
///
/// Usage:
/// ```dart
/// final svc = EncryptionService(storage: FlutterSecureStorage());
/// await svc.initialize();
/// final cipher = svc.encrypt("patient name");
/// final plain  = svc.decrypt(cipher);
/// ```
class EncryptionService {
  static const _keyAlias = 'bariatric_aes_key_v1';

  final FlutterSecureStorage _storage;
  final Logger _logger;

  enc.Encrypter? _encrypter;
  bool _initialized = false;

  EncryptionService({
    required FlutterSecureStorage storage,
    Logger? logger,
  })  : _storage = storage,
        _logger = logger ?? Logger();

  /// Returns true when the service has a valid key loaded.
  bool get isInitialized => _initialized;

  /// Initializes the service: loads existing key or generates a new one.
  /// Must be called before [encrypt] or [decrypt].
  Future<Either<Failure, Unit>> initialize() async {
    try {
      String? storedKey = await _storage.read(key: _keyAlias);

      if (storedKey == null) {
        _logger.i('EncryptionService: generating new AES-256 key.');
        final newKey = enc.Key.fromSecureRandom(32); // 256 bits
        storedKey = base64Encode(newKey.bytes);
        await _storage.write(key: _keyAlias, value: storedKey);
      }

      final keyBytes = base64Decode(storedKey);
      final key = enc.Key(Uint8List.fromList(keyBytes));
      _encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
      _initialized = true;

      return const Right(unit);
    } catch (e) {
      _logger.e('EncryptionService: initialization failed.', error: e);
      return Left(EncryptionFailure(
        message: 'No se pudo inicializar el servicio de cifrado: $e',
      ));
    }
  }

  /// Encrypts [plainText] using AES-256-CBC with a random IV.
  ///
  /// Returns a base64-encoded string in the format `{iv_base64}:{cipher_base64}`.
  /// Throws [StateError] if [initialize] has not been called.
  String encrypt(String plainText) {
    _assertInitialized();
    final iv = enc.IV.fromSecureRandom(16); // 128-bit IV
    final encrypted = _encrypter!.encrypt(plainText, iv: iv);
    final ivBase64 = base64Encode(iv.bytes);
    return '$ivBase64:${encrypted.base64}';
  }

  /// Decrypts a value previously produced by [encrypt].
  ///
  /// Expects the format `{iv_base64}:{cipher_base64}`.
  /// Returns the original plain text, or throws on malformed input.
  String decrypt(String cipherText) {
    _assertInitialized();
    final parts = cipherText.split(':');
    if (parts.length != 2) {
      throw ArgumentError('Formato de cifrado inválido. Se esperaba iv:ciphertext.');
    }
    final iv = enc.IV(Uint8List.fromList(base64Decode(parts[0])));
    final encrypted = enc.Encrypted.fromBase64(parts[1]);
    return _encrypter!.decrypt(encrypted, iv: iv);
  }

  /// Encrypts [plainText] if non-null and non-empty; otherwise returns null.
  String? encryptNullable(String? plainText) {
    if (plainText == null || plainText.isEmpty) return null;
    return encrypt(plainText);
  }

  /// Decrypts [cipherText] if non-null and non-empty; otherwise returns null.
  String? decryptNullable(String? cipherText) {
    if (cipherText == null || cipherText.isEmpty) return null;
    return decrypt(cipherText);
  }

  /// Encrypts raw [bytes] using AES-256-CBC.
  ///
  /// Converts the bytes to a base64 string, encrypts with [encrypt], then
  /// returns the cipher payload as UTF-8 encoded bytes suitable for writing
  /// to disk.
  Uint8List encryptBytes(Uint8List bytes) {
    _assertInitialized();
    final base64Input = base64Encode(bytes);
    final cipherText = encrypt(base64Input);
    return Uint8List.fromList(cipherText.codeUnits);
  }

  /// Decrypts bytes previously produced by [encryptBytes].
  ///
  /// Interprets [encryptedBytes] as UTF-8 text (the cipher payload), decrypts
  /// with [decrypt], then base64-decodes to recover the original bytes.
  Uint8List decryptBytes(Uint8List encryptedBytes) {
    _assertInitialized();
    final cipherText = String.fromCharCodes(encryptedBytes);
    final base64Output = decrypt(cipherText);
    return base64Decode(base64Output);
  }

  /// Re-encrypts all sensitive fields after a key rotation.
  ///
  /// Rotates the stored key and returns the new key's base64 representation.
  /// Caller is responsible for re-encrypting stored records after this call.
  Future<Either<Failure, String>> rotateKey() async {
    try {
      final newKey = enc.Key.fromSecureRandom(32);
      final newKeyBase64 = base64Encode(newKey.bytes);
      await _storage.write(key: _keyAlias, value: newKeyBase64);
      _encrypter = enc.Encrypter(enc.AES(newKey, mode: enc.AESMode.cbc));
      _logger.i('EncryptionService: key rotated successfully.');
      return Right(newKeyBase64);
    } catch (e) {
      return Left(EncryptionFailure(
        message: 'Error durante la rotación de clave: $e',
      ));
    }
  }

  void _assertInitialized() {
    if (!_initialized || _encrypter == null) {
      throw StateError(
        'EncryptionService no está inicializado. Llame initialize() primero.',
      );
    }
  }
}
