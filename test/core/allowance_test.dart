import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/allowance.dart';

void main() {
  test('jatah per hari = (saldo - tagihan - tabungan) / sisa hari', () {
    final r = computeAllowance(
      balance: 1000000,
      fixedBills: 200000,
      savings: 100000,
      today: DateTime(2026, 12, 20),
      paydayDay: 25,
    );
    expect(r.daysLeft, 5);
    expect(r.spendable, 700000);
    expect(r.perDay, 140000);
    expect(r.overspent, isFalse);
  });

  test('pembagian dibulatkan ke bawah', () {
    final r = computeAllowance(
      balance: 100000,
      fixedBills: 0,
      savings: 0,
      today: DateTime(2026, 12, 22),
      paydayDay: 25,
    );
    expect(r.daysLeft, 3);
    expect(r.perDay, 33333);
  });

  test('uang tidak cukup untuk tagihan: jatah 0 dan ditandai overspent', () {
    final r = computeAllowance(
      balance: 100000,
      fixedBills: 300000,
      savings: 0,
      today: DateTime(2026, 12, 20),
      paydayDay: 25,
    );
    expect(r.perDay, 0);
    expect(r.spendable, -200000);
    expect(r.overspent, isTrue);
  });

  test('pada hari gajian, hitung sampai gajian bulan depan', () {
    final r = computeAllowance(
      balance: 3100000,
      fixedBills: 0,
      savings: 0,
      today: DateTime(2026, 12, 25),
      paydayDay: 25,
    );
    expect(r.daysLeft, 31);
    expect(r.perDay, 100000);
  });

  test('sisa hari tidak pernah nol sehingga tidak ada pembagian nol', () {
    final r = computeAllowance(
      balance: 50000,
      fixedBills: 0,
      savings: 0,
      today: DateTime(2026, 12, 24),
      paydayDay: 25,
    );
    expect(r.daysLeft, 1);
    expect(r.perDay, 50000);
  });
}
