import 'date_utils.dart';

class AllowanceResult {
  const AllowanceResult({
    required this.perDay,
    required this.daysLeft,
    required this.spendable,
    required this.overspent,
  });

  /// Jatah aman per hari, dibulatkan ke bawah, tidak pernah negatif.
  final int perDay;

  /// Sisa hari sampai gajian berikutnya, termasuk hari ini (minimal 1).
  final int daysLeft;

  /// Uang yang bebas dipakai: saldo dikurangi tagihan tetap dan tabungan.
  final int spendable;

  /// True bila uang tidak cukup menutup tagihan dan tabungan.
  final bool overspent;
}

AllowanceResult computeAllowance({
  required int balance,
  required int fixedBills,
  required int savings,
  required DateTime today,
  required int paydayDay,
}) {
  final daysLeft = daysUntilPayday(today, paydayDay);
  final spendable = balance - fixedBills - savings;
  final perDay = spendable <= 0 ? 0 : spendable ~/ daysLeft;
  return AllowanceResult(
    perDay: perDay,
    daysLeft: daysLeft,
    spendable: spendable,
    overspent: spendable < 0,
  );
}
