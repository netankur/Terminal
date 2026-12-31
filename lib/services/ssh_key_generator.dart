import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:pinenacl/ed25519.dart';

class GeneratedSshKeyPair {
  final String privateKeyPem;
  final String publicKeyOpenSsh;

  const GeneratedSshKeyPair({
    required this.privateKeyPem,
    required this.publicKeyOpenSsh,
  });
}

class SshKeyGenerator {
  static GeneratedSshKeyPair generateEd25519({
    String comment = 'netankur-terminal',
  }) {
    final signingKey = SigningKey.generate();
    final seed = Uint8List.fromList(signingKey.seed);
    final pubKey = Uint8List.fromList(signingKey.verifyKey.asTypedList);

    // Build OpenSSH public key blob: string("ssh-ed25519") + string(pubkey)
    final pubBlob = _concat([
      _sshString(utf8.encode('ssh-ed25519')),
      _sshString(pubKey),
    ]);
    final publicKeyOpenSsh =
        'ssh-ed25519 ${base64Encode(pubBlob)} $comment';

    // Build OpenSSH private key section (openssh-key-v1, unencrypted)
    final checkInt = _randomUint32Bytes();
    final ed25519Priv = Uint8List.fromList([...seed, ...pubKey]);
    final rawPrivSection = _concat([
      checkInt,
      checkInt,
      _sshString(utf8.encode('ssh-ed25519')),
      _sshString(pubKey),
      _sshString(ed25519Priv),
      _sshString(utf8.encode(comment)),
    ]);

    // Pad to 8-byte boundary with 1, 2, 3, ...
    final padLen = (8 - (rawPrivSection.length % 8)) % 8;
    final padding = Uint8List.fromList(
      List.generate(padLen, (i) => i + 1),
    );
    final privSection = _concat([rawPrivSection, padding]);

    final fullKey = _concat([
      utf8.encode('openssh-key-v1\x00'),
      _sshString(utf8.encode('none')), // ciphername
      _sshString(utf8.encode('none')), // kdfname
      _sshString(Uint8List(0)), // kdfoptions
      _uint32(1), // number of keys
      _sshString(pubBlob),
      _sshString(privSection),
    ]);

    final b64 = base64Encode(fullKey);
    final wrapped = _wrap70(b64);
    final privateKeyPem =
        '-----BEGIN OPENSSH PRIVATE KEY-----\n'
        '$wrapped\n'
        '-----END OPENSSH PRIVATE KEY-----\n';

    return GeneratedSshKeyPair(
      privateKeyPem: privateKeyPem,
      publicKeyOpenSsh: publicKeyOpenSsh,
    );
  }

  static Uint8List _uint32(int value) {
    final bd = ByteData(4)..setUint32(0, value, Endian.big);
    return bd.buffer.asUint8List();
  }

  static Uint8List _sshString(List<int> data) {
    return _concat([_uint32(data.length), data]);
  }

  static Uint8List _randomUint32Bytes() {
    final rng = Random.secure();
    return Uint8List.fromList(List.generate(4, (_) => rng.nextInt(256)));
  }

  static Uint8List _concat(List<List<int>> parts) {
    final builder = BytesBuilder(copy: false);
    for (final part in parts) {
      builder.add(part);
    }
    return builder.toBytes();
  }

  static String _wrap70(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i += 70) {
      final end = (i + 70 < input.length) ? i + 70 : input.length;
      if (i > 0) buf.write('\n');
      buf.write(input.substring(i, end));
    }
    return buf.toString();
  }
}
