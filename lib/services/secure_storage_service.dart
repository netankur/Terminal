import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  String _passwordKey(String profileId) => 'ssh_pw_$profileId';
  String _privateKeyKey(String profileId) => 'ssh_pk_$profileId';
  String _passphraseKey(String profileId) => 'ssh_pp_$profileId';

  Future<void> savePassword(String profileId, String password) async {
    await _storage.write(key: _passwordKey(profileId), value: password);
  }

  Future<String?> getPassword(String profileId) async {
    return _storage.read(key: _passwordKey(profileId));
  }

  Future<void> savePrivateKey(
    String profileId,
    String privateKey, {
    String? passphrase,
  }) async {
    await _storage.write(key: _privateKeyKey(profileId), value: privateKey);
    if (passphrase != null && passphrase.isNotEmpty) {
      await _storage.write(key: _passphraseKey(profileId), value: passphrase);
    } else {
      await _storage.delete(key: _passphraseKey(profileId));
    }
  }

  Future<String?> getPrivateKey(String profileId) async {
    return _storage.read(key: _privateKeyKey(profileId));
  }

  Future<String?> getPassphrase(String profileId) async {
    return _storage.read(key: _passphraseKey(profileId));
  }

  Future<void> deleteCredentials(String profileId) async {
    await Future.wait([
      _storage.delete(key: _passwordKey(profileId)),
      _storage.delete(key: _privateKeyKey(profileId)),
      _storage.delete(key: _passphraseKey(profileId)),
    ]);
  }
}
