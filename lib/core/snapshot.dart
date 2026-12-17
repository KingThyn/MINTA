import 'models.dart';
import 'settings.dart';

/// Seluruh data pengguna pada satu saat. Semua nilai turunan (saldo, laporan,
/// anggaran) dihitung dari sini.
class Snapshot {
  const Snapshot({
    required this.wallets,
    required this.categories,
    required this.txs,
    required this.budgets,
    required this.settings,
  });

  final List<Wallet> wallets;
  final List<Category> categories;
  final List<MoneyTx> txs;
  final List<Budget> budgets;
  final AppSettings settings;
}
