import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/pin.dart';

void main() {
  test('PIN yang benar lolos, yang salah ditolak', () {
    final salt = generateSalt();
    final hash = hashPin('1234', salt);
    expect(verifyPin('1234', salt, hash), isTrue);
    expect(verifyPin('1235', salt, hash), isFalse);
  });

  test('hash tidak mengandung PIN dan berbeda untuk salt yang berbeda', () {
    final h1 = hashPin('1234', 'aaaa');
    final h2 = hashPin('1234', 'bbbb');
    expect(h1.contains('1234'), isFalse);
    expect(h1, isNot(h2));
  });

  test('salt acak berbeda tiap kali dan tidak kosong', () {
    final a = generateSalt();
    final b = generateSalt();
    expect(a, isNotEmpty);
    expect(a, isNot(b));
  });

  test('PIN valid hanya 4 sampai 6 angka', () {
    expect(isValidPin('1234'), isTrue);
    expect(isValidPin('123456'), isTrue);
    expect(isValidPin('123'), isFalse);
    expect(isValidPin('1234567'), isFalse);
    expect(isValidPin('12a4'), isFalse);
  });
}
