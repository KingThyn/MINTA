import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/budget.dart';
import 'package:minta/core/models.dart';

void main() {
  group('budgetStatus', () {
    test('di bawah 80% aman', () {
      final s = budgetStatus(limit: 1000000, spent: 700000);
      expect(s.level, BudgetLevel.ok);
      expect(s.ratio, closeTo(0.7, 1e-9));
      expect(s.remaining, 300000);
    });

    test('80% tepat sudah peringatan', () {
      expect(budgetStatus(limit: 1000000, spent: 800000).level, BudgetLevel.warning);
    });

    test('100% tepat sudah lewat batas', () {
      expect(budgetStatus(limit: 1000000, spent: 1000000).level, BudgetLevel.over);
    });

    test('sisa negatif bila lewat batas', () {
      expect(budgetStatus(limit: 1000000, spent: 1200000).remaining, -200000);
    });

    test('batas 0 berarti anggaran tidak aktif', () {
      expect(budgetStatus(limit: 0, spent: 5000).level, BudgetLevel.none);
    });
  });

  group('crossedLevels', () {
    test('menyeberang 80% saja', () {
      expect(crossedLevels(limit: 1000000, before: 790000, after: 810000),
          [BudgetLevel.warning]);
    });

    test('melompat melewati 80% dan 100% sekaligus', () {
      expect(crossedLevels(limit: 1000000, before: 700000, after: 1200000),
          [BudgetLevel.warning, BudgetLevel.over]);
    });

    test('sudah di atas 80% dan belum 100%: tidak ada yang baru', () {
      expect(crossedLevels(limit: 1000000, before: 800000, after: 850000), isEmpty);
    });

    test('menyentuh 100% tepat', () {
      expect(crossedLevels(limit: 1000000, before: 990000, after: 1000000),
          [BudgetLevel.over]);
    });

    test('batas 0 tidak pernah menghasilkan peringatan', () {
      expect(crossedLevels(limit: 0, before: 0, after: 999), isEmpty);
    });
  });

  group('spentInMonth', () {
    test('hanya pengeluaran kategori itu pada bulan itu', () {
      final txs = [
        MoneyTx(id: 1, type: TxType.expense, amount: 10000, walletId: 1, categoryId: 5, date: DateTime(2026, 12, 3)),
        MoneyTx(id: 2, type: TxType.expense, amount: 20000, walletId: 1, categoryId: 5, date: DateTime(2026, 12, 30)),
        MoneyTx(id: 3, type: TxType.expense, amount: 99999, walletId: 1, categoryId: 5, date: DateTime(2026, 11, 30)),
        MoneyTx(id: 4, type: TxType.expense, amount: 88888, walletId: 1, categoryId: 6, date: DateTime(2026, 12, 3)),
        MoneyTx(id: 5, type: TxType.income, amount: 77777, walletId: 1, categoryId: 5, date: DateTime(2026, 12, 3)),
      ];
      expect(spentInMonth(txs, 5, DateTime(2026, 12, 15)), 30000);
    });
  });
}
