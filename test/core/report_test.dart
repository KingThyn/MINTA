import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/models.dart';
import 'package:minta/core/report.dart';

MoneyTx e(int id, int amount, int cat, DateTime date) => MoneyTx(
    id: id, type: TxType.expense, amount: amount, walletId: 1, categoryId: cat, date: date);

void main() {
  final txs = [
    e(1, 50000, 1, DateTime(2026, 12, 2)),
    e(2, 30000, 2, DateTime(2026, 12, 10)),
    e(3, 20000, 1, DateTime(2026, 12, 20)),
    MoneyTx(id: 4, type: TxType.income, amount: 5000000, walletId: 1, categoryId: 10, date: DateTime(2026, 12, 1)),
    MoneyTx(id: 5, type: TxType.transfer, amount: 100000, walletId: 1, toWalletId: 2, date: DateTime(2026, 12, 5)),
    e(6, 40000, 1, DateTime(2026, 11, 15)),
  ];

  group('expenseByCategory', () {
    test('menjumlah per kategori dan mengurutkan dari terbesar', () {
      final r = expenseByCategory(txs, DateTime(2026, 12, 1));
      expect(r.map((c) => c.categoryId), [1, 2]);
      expect(r.map((c) => c.total), [70000, 30000]);
    });

    test('bulan tanpa pengeluaran menghasilkan daftar kosong', () {
      expect(expenseByCategory(txs, DateTime(2026, 1, 1)), isEmpty);
    });
  });

  group('monthlyTotals', () {
    test('enam bulan berurutan dari terlama, bulan kosong tetap ada', () {
      final r = monthlyTotals(txs, DateTime(2026, 12, 1), count: 6);
      expect(r.length, 6);
      expect(r.first.month, DateTime(2026, 7, 1));
      expect(r.last.month, DateTime(2026, 12, 1));
      expect(r.first.expense, 0);
    });

    test('transfer tidak dihitung sebagai pemasukan atau pengeluaran', () {
      final r = monthlyTotals(txs, DateTime(2026, 12, 1), count: 2);
      expect(r.last.expense, 100000);
      expect(r.last.income, 5000000);
      expect(r.first.expense, 40000);
    });
  });

  group('compareMonths', () {
    test('naik', () {
      final c = compareMonths(100000, 40000);
      expect(c.delta, 60000);
      expect(c.percent, closeTo(150.0, 1e-9));
    });

    test('turun', () {
      final c = compareMonths(50, 100);
      expect(c.delta, -50);
      expect(c.percent, closeTo(-50.0, 1e-9));
    });

    test('bulan lalu nol: persen tidak terdefinisi', () {
      expect(compareMonths(100, 0).percent, isNull);
      expect(compareMonths(0, 0).percent, isNull);
      expect(compareMonths(0, 0).delta, 0);
    });
  });
}
