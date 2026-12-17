import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/settings.dart';

void main() {
  test('nilai awal: gajian tanggal 25, tanpa tagihan dan tabungan, tanpa PIN', () {
    const s = AppSettings();
    expect(s.paydayDay, 25);
    expect(s.fixedBills, 0);
    expect(s.savings, 0);
    expect(s.hasPin, isFalse);
    expect(s.learned, isEmpty);
  });

  test('copyWith mengubah satu nilai saja', () {
    const s = AppSettings(paydayDay: 1, fixedBills: 100);
    final t = s.copyWith(savings: 50);
    expect(t.paydayDay, 1);
    expect(t.fixedBills, 100);
    expect(t.savings, 50);
  });

  test('copyWith bisa menghapus PIN', () {
    final s = const AppSettings().copyWith(pinHash: 'h', pinSalt: 's');
    expect(s.hasPin, isTrue);
    expect(s.copyWith(clearPin: true).hasPin, isFalse);
  });

  test('tanggal gajian dibatasi 1 sampai 31', () {
    expect(const AppSettings(paydayDay: 0).paydayDay, 1);
    expect(const AppSettings(paydayDay: 45).paydayDay, 31);
  });

  test('toMap lalu fromMap mengembalikan nilai yang sama', () {
    const s = AppSettings(paydayDay: 5, fixedBills: 7, savings: 9, learned: {'a': 2}, pinHash: 'h', pinSalt: 's');
    final t = AppSettings.fromMap(s.toMap());
    expect(t.paydayDay, 5);
    expect(t.fixedBills, 7);
    expect(t.savings, 9);
    expect(t.learned, {'a': 2});
    expect(t.pinHash, 'h');
    expect(t.pinSalt, 's');
  });
}
