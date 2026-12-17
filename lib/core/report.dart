import 'date_utils.dart';
import 'models.dart';

class CategoryTotal {
  const CategoryTotal(this.categoryId, this.total);

  /// Null untuk pengeluaran tanpa kategori.
  final int? categoryId;
  final int total;
}

class MonthTotal {
  const MonthTotal({required this.month, required this.income, required this.expense});

  /// Selalu tanggal 1 pada bulan tersebut.
  final DateTime month;
  final int income;
  final int expense;
}

class MonthComparison {
  const MonthComparison({
    required this.current,
    required this.previous,
    required this.delta,
    required this.percent,
  });

  final int current;
  final int previous;
  final int delta;

  /// Null bila bulan pembanding bernilai 0.
  final double? percent;
}

/// Pengeluaran per kategori pada satu bulan, terbesar lebih dulu.
List<CategoryTotal> expenseByCategory(List<MoneyTx> txs, DateTime month) {
  final peta = <int?, int>{};
  for (final t in txs) {
    if (t.type == TxType.expense && isSameMonth(t.date, month)) {
      peta[t.categoryId] = (peta[t.categoryId] ?? 0) + t.amount;
    }
  }
  final hasil = [for (final e in peta.entries) CategoryTotal(e.key, e.value)];
  hasil.sort((a, b) => b.total.compareTo(a.total));
  return hasil;
}

/// Pemasukan dan pengeluaran per bulan; [count] bulan berakhir di [endMonth],
/// urut dari yang terlama. Transfer diabaikan.
List<MonthTotal> monthlyTotals(List<MoneyTx> txs, DateTime endMonth, {int count = 6}) {
  final awal = DateTime(endMonth.year, endMonth.month, 1);
  final hasil = <MonthTotal>[];
  for (var i = count - 1; i >= 0; i--) {
    final bulan = addMonths(awal, -i);
    var masuk = 0, keluar = 0;
    for (final t in txs) {
      if (!isSameMonth(t.date, bulan)) continue;
      if (t.type == TxType.income) masuk += t.amount;
      if (t.type == TxType.expense) keluar += t.amount;
    }
    hasil.add(MonthTotal(month: bulan, income: masuk, expense: keluar));
  }
  return hasil;
}

MonthComparison compareMonths(int current, int previous) {
  final delta = current - previous;
  return MonthComparison(
    current: current,
    previous: previous,
    delta: delta,
    percent: previous == 0 ? null : delta / previous * 100,
  );
}
