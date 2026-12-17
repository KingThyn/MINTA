import 'date_utils.dart';
import 'models.dart';

enum BudgetLevel { none, ok, warning, over }

class BudgetStatus {
  const BudgetStatus({
    required this.limit,
    required this.spent,
    required this.ratio,
    required this.level,
    required this.remaining,
  });

  final int limit;
  final int spent;
  final double ratio;
  final BudgetLevel level;
  final int remaining;
}

bool _warn(int limit, int spent) => spent * 10 >= limit * 8;
bool _over(int limit, int spent) => spent >= limit;

BudgetStatus budgetStatus({required int limit, required int spent}) {
  if (limit <= 0) {
    return BudgetStatus(
        limit: limit, spent: spent, ratio: 0, level: BudgetLevel.none, remaining: 0);
  }
  final level = _over(limit, spent)
      ? BudgetLevel.over
      : _warn(limit, spent)
          ? BudgetLevel.warning
          : BudgetLevel.ok;
  return BudgetStatus(
    limit: limit,
    spent: spent,
    ratio: spent / limit,
    level: level,
    remaining: limit - spent,
  );
}

/// Ambang (80% dan 100%) yang baru terlewati oleh perubahan [before] -> [after].
List<BudgetLevel> crossedLevels({
  required int limit,
  required int before,
  required int after,
}) {
  if (limit <= 0) return const [];
  final hasil = <BudgetLevel>[];
  if (!_warn(limit, before) && _warn(limit, after)) hasil.add(BudgetLevel.warning);
  if (!_over(limit, before) && _over(limit, after)) hasil.add(BudgetLevel.over);
  return hasil;
}

/// Total pengeluaran kategori [categoryId] pada bulan dari [month].
int spentInMonth(List<MoneyTx> txs, int categoryId, DateTime month) {
  var total = 0;
  for (final t in txs) {
    if (t.type == TxType.expense &&
        t.categoryId == categoryId &&
        isSameMonth(t.date, month)) {
      total += t.amount;
    }
  }
  return total;
}
