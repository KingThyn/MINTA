import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

String generateSalt() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
  return base64UrlEncode(bytes);
}

String hashPin(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

bool verifyPin(String pin, String salt, String expectedHash) {
  final h = hashPin(pin, salt);
  if (h.length != expectedHash.length) return false;
  var diff = 0;
  for (var i = 0; i < h.length; i++) {
    diff |= h.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
  }
  return diff == 0;
}

bool isValidPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);
