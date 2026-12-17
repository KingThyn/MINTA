import '../core/defaults.dart';
import '../core/models.dart';
import '../core/settings.dart';
import '../core/snapshot.dart';
import 'repo.dart';

/// Implementasi di memori: dipakai tes widget dan demo web.
class InMemoryRepo implements Repo {
  InMemoryRepo({bool seed = true})
      : _wallets = seed ? [...defaultWallets()] : [],
        _categories = seed ? [...defaultCategories()] : [] {
    _nextWalletId = _maxId(_wallets.map((w) => w.id)) + 1;
  }

  List<Wallet> _wallets;
  List<Category> _categories;
  final List<MoneyTx> _txs = [];
  final List<Budget> _budgets = [];
  AppSettings _settings = const AppSettings();
  int _nextTxId = 1;
  late int _nextWalletId;

  static int _maxId(Iterable<int> ids) => ids.fold(0, (a, b) => b > a ? b : a);

  @override
  Future<Snapshot> load() async => Snapshot(
        wallets: List.unmodifiable(_wallets),
        categories: List.unmodifiable(_categories),
        txs: List.unmodifiable(_txs),
        budgets: List.unmodifiable(_budgets),
        settings: _settings,
      );

  @override
  Future<MoneyTx> addTx(MoneyTx tx) async {
    final saved = tx.copyWith(id: _nextTxId++);
    _txs.add(saved);
    return saved;
  }

  @override
  Future<void> updateTx(MoneyTx tx) async {
    final i = _txs.indexWhere((t) => t.id == tx.id);
    if (i >= 0) _txs[i] = tx;
  }

  @override
  Future<void> deleteTx(int id) async => _txs.removeWhere((t) => t.id == id);

  @override
  Future<void> restoreTx(MoneyTx tx) async {
    _txs.removeWhere((t) => t.id == tx.id);
    _txs.add(tx);
    if (tx.id >= _nextTxId) _nextTxId = tx.id + 1;
  }

  @override
  Future<Wallet> addWallet(Wallet w) async {
    final saved = Wallet(
      id: _nextWalletId++,
      name: w.name,
      initialBalance: w.initialBalance,
      aliases: w.aliases,
      countsInAllowance: w.countsInAllowance,
    );
    _wallets = [..._wallets, saved];
    return saved;
  }

  @override
  Future<void> updateWallet(Wallet w) async {
    _wallets = [for (final x in _wallets) x.id == w.id ? w : x];
  }

  @override
  Future<bool> deleteWallet(int id) async {
    if (_txs.any((t) => t.walletId == id || t.toWalletId == id)) return false;
    _wallets = _wallets.where((w) => w.id != id).toList();
    return true;
  }

  @override
  Future<void> setBudget(Budget b) async {
    _budgets.removeWhere((x) => x.categoryId == b.categoryId);
    if (b.monthlyLimit > 0) _budgets.add(b);
  }

  @override
  Future<void> saveSettings(AppSettings s) async => _settings = s;

  @override
  Future<void> replaceAll(Snapshot s) async {
    _wallets = [...s.wallets];
    _categories = [...s.categories];
    _txs
      ..clear()
      ..addAll(s.txs);
    _budgets
      ..clear()
      ..addAll(s.budgets);
    _settings = s.settings.copyWith(pinHash: _settings.pinHash, pinSalt: _settings.pinSalt);
    final maxTx = _maxId(s.txs.map((t) => t.id));
    if (maxTx >= _nextTxId) _nextTxId = maxTx + 1;
    final maxW = _maxId(s.wallets.map((w) => w.id));
    if (maxW >= _nextWalletId) _nextWalletId = maxW + 1;
  }

  @override
  Future<void> close() async {}
}
