import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Salted, stretched hash of the app-lock PIN, so the PIN itself is never saved.
///
/// The lock keeps a curious person with an unlocked phone out of the marks. It
/// doesn't encrypt the database; the phone's own screen lock does that.
class PinHash {
  const PinHash(this.salt, this.hash, this.rounds);

  static const minDigits = 4;
  static const maxDigits = 8;
  static const defaultRounds = 20000;

  final Uint8List salt;
  final Uint8List hash;
  final int rounds;

  factory PinHash.create(String pin) {
    final rnd = Random.secure();
    final salt = Uint8List.fromList([for (var i = 0; i < 16; i++) rnd.nextInt(256)]);
    return PinHash(salt, _derive(pin, salt, defaultRounds), defaultRounds);
  }

  factory PinHash.parse(String s) {
    final p = s.split(r'$');
    return PinHash(base64Decode(p[1]), base64Decode(p[2]), int.parse(p[0]));
  }

  bool matches(String pin) {
    final other = _derive(pin, salt, rounds);
    var diff = other.length ^ hash.length;
    for (var i = 0; i < min(other.length, hash.length); i++) {
      diff |= other[i] ^ hash[i];
    }
    return diff == 0;
  }

  /// PBKDF2-HMAC-SHA256, one 32-byte block.
  static Uint8List _derive(String pin, Uint8List salt, int rounds) {
    final mac = Hmac(sha256, utf8.encode(pin));
    var u = Uint8List.fromList(mac.convert([...salt, 0, 0, 0, 1]).bytes);
    final out = Uint8List.fromList(u);
    for (var i = 1; i < rounds; i++) {
      u = Uint8List.fromList(mac.convert(u).bytes);
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return out;
  }

  @override
  String toString() => '$rounds\$${base64Encode(salt)}\$${base64Encode(hash)}';
}
