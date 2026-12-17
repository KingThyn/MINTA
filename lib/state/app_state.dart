import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../core/allowance.dart';
import '../core/backup.dart';
import '../core/balance.dart';
import '../core/budget.dart';
import '../core/csv.dart' as csv;
import '../core/date_utils.dart';
import '../core/models.dart';
import '../core/pin.dart';
import '../core/quick_parser.dart';
import '../core/settings.dart';
import '../core/snapshot.dart';
import '../data/repo.dart';

/// Peringatan anggaran yang baru saja terlewati oleh sebuah transaksi.
class BudgetAlert {
  const BudgetAlert({
    required this.category,
    required this.level,
    required this.limit,
    required this.spent,
  });

  final Category category;

  /// [BudgetLevel.warning] (80%) atau [BudgetLevel.over] (100%).
  final BudgetLevel level;
  final int limit;
  final int spent;
}

class AddOutcome {
  const AddOutcome(this.tx, this.alerts);
  final MoneyTx tx;
  final List<BudgetAlert> alerts;
}

/// Keadaan aplikasi. Menyimpan lewat [Repo] lalu memuat ulang, sehingga
/// tampilan selalu sama dengan isi penyimpanan.
class AppState extends ChangeNotifier {
  AppState(this.repo, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Repo repo;
  final DateTime Function() _clock;

  Snapshot? _data;
  bool _locked = false;
  int _lockSuspended = 0;

  bool get loaded => _data != null;
  bool get locked => _locked;
  DateTime get today => dateOnly(_clock());

  Snapshot get _d => _data ?? (throw StateError('AppState.init() belum dipanggil'));
  List<Wallet> get wallets => _d.wallets;
  List<Category> get categories => _d.categories;
  List<MoneyTx> get txs => _d.txs;
  List<Budget> get budgets => _d.budgets;
  AppSettings get settings => _d.settings;

  Future<void> init() async {
    final pertama = !loaded;
    await _reload();
    if (pertama) _locked = settings.hasPin;
    notifyListeners();
  }

  Future<void> _reload() async {
    final s = await repo.load();
    final urut = [...s.txs]..sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : b.id.compareTo(a.id);
      });
    _data = Snapshot(
      wallets: s.wallets,
      categories: s.categories,
      txs: urut,
      budgets: s.budgets,
      settings: s.settings,
    );
  }

  Future<void> _mutasi(Future<void> Function() kerja) async {
    await kerja();
    await _reload();
    notifyListeners();
  }

  // ------------------------------------------------------------ saldo & jatah

  int balanceOf(Wallet w) => walletBalance(w, txs);

  /// Total saldo dompet yang ikut dihitung dalam jatah harian.
  int get totalBalance => allowanceBalance(wallets, txs);

  AllowanceResult get allowance => computeAllowance(
        balance: totalBalance,
        fixedBills: settings.fixedBills,
        savings: settings.savings,
        today: today,
        paydayDay: settings.paydayDay,
      );

  Category? categoryById(int? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Wallet? walletById(int? id) {
    if (id == null) return null;
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  // ------------------------------------------------------------ transaksi

  int get defaultWalletId => wallets.isEmpty ? 0 : wallets.first.id;

  ParsedEntry parse(String text) => parseQuickEntry(
        text,
        ParseContext(
          wallets: wallets,
          categories: categories,
          learned: settings.learned,
          now: _clock(),
          defaultWalletId: defaultWalletId,
        ),
      );

  void _validasi(MoneyTx t) {
    if (t.amount <= 0) throw ArgumentError('Nominal harus lebih dari nol.');
    if (walletById(t.walletId) == null) throw ArgumentError('Dompet tidak ditemukan.');
    if (t.type == TxType.transfer) {
      if (t.toWalletId == null || walletById(t.toWalletId) == null) {
        throw ArgumentError('Pilih dompet tujuan.');
      }
      if (t.toWalletId == t.walletId) {
        throw ArgumentError('Dompet asal dan tujuan tidak boleh sama.');
      }
    }
  }

  MoneyTx _bersihkan(MoneyTx t) => t.type == TxType.transfer
      ? MoneyTx(
          id: t.id, type: t.type, amount: t.amount, walletId: t.walletId,
          toWalletId: t.toWalletId, date: dateOnly(t.date), note: t.note.trim())
      : MoneyTx(
          id: t.id, type: t.type, amount: t.amount, walletId: t.walletId,
          categoryId: t.categoryId, date: dateOnly(t.date), note: t.note.trim());

  Future<AddOutcome> addTx(MoneyTx tx) async {
    _validasi(tx);
    final bersih = _bersihkan(tx);
    final alerts = _hitungPeringatan(bersih);
    late MoneyTx tersimpan;
    await _mutasi(() async => tersimpan = await repo.addTx(bersih));
    return AddOutcome(tersimpan, alerts);
  }

  List<BudgetAlert> _hitungPeringatan(MoneyTx t) {
    if (t.type != TxType.expense || t.categoryId == null) return const [];
    if (!isSameMonth(t.date, today)) return const [];
    final cat = categoryById(t.categoryId);
    if (cat == null) return const [];
    final budget = budgets.where((b) => b.categoryId == t.categoryId).firstOrNull;
    if (budget == null) return const [];
    final sebelum = spentInMonth(txs, t.categoryId!, today);
    final sesudah = sebelum + t.amount;
    return [
      for (final level in crossedLevels(limit: budget.monthlyLimit, before: sebelum, after: sesudah))
        BudgetAlert(category: cat, level: level, limit: budget.monthlyLimit, spent: sesudah)
    ];
  }

  Future<void> updateTx(MoneyTx tx) async {
    _validasi(tx);
    await _mutasi(() => repo.updateTx(_bersihkan(tx)));
  }

  /// Menghapus dan mengembalikan transaksi yang dihapus agar bisa dibatalkan.
  Future<MoneyTx?> deleteTx(int id) async {
    final ada = txs.where((t) => t.id == id).firstOrNull;
    if (ada == null) return null;
    await _mutasi(() => repo.deleteTx(id));
    return ada;
  }

  Future<void> restoreTx(MoneyTx tx) => _mutasi(() => repo.restoreTx(tx));

  /// Mempelajari kata dari [note] sebagai aturan kategori pribadi.
  Future<bool> learnFrom(String note, int categoryId) async {
    final kata = learnKeyword(note);
    if (kata == null) return false;
    if (settings.learned[kata] == categoryId) return true;
    await saveSettings(settings.copyWith(learned: {...settings.learned, kata: categoryId}));
    return true;
  }

  // ------------------------------------------------------------ dompet

  Future<Wallet> addWallet(Wallet w) async {
    if (w.name.trim().isEmpty) throw ArgumentError('Nama dompet tidak boleh kosong.');
    late Wallet saved;
    await _mutasi(() async => saved = await repo.addWallet(w.copyWith(name: w.name.trim())));
    return saved;
  }

  Future<void> updateWallet(Wallet w) async {
    if (w.name.trim().isEmpty) throw ArgumentError('Nama dompet tidak boleh kosong.');
    await _mutasi(() => repo.updateWallet(w.copyWith(name: w.name.trim())));
  }

  Future<bool> deleteWallet(int id) async {
    var berhasil = false;
    await _mutasi(() async => berhasil = await repo.deleteWallet(id));
    return berhasil;
  }

  // ------------------------------------------------------------ anggaran

  Future<void> setBudget(Budget b) => _mutasi(() => repo.setBudget(b));

  BudgetStatus budgetStatusFor(Budget b) => budgetStatus(
        limit: b.monthlyLimit,
        spent: spentInMonth(txs, b.categoryId, today),
      );

  // ------------------------------------------------------------ pengaturan & PIN

  Future<void> saveSettings(AppSettings s) => _mutasi(() => repo.saveSettings(s));

  Future<void> setPin(String pin) async {
    if (!isValidPin(pin)) throw ArgumentError('PIN harus 4 sampai 6 angka.');
    final salt = generateSalt();
    await saveSettings(settings.copyWith(pinHash: hashPin(pin, salt), pinSalt: salt));
    _locked = false;
    notifyListeners();
  }

  Future<bool> removePin(String pin) async {
    if (!settings.hasPin) return true;
    if (!verifyPin(pin, settings.pinSalt!, settings.pinHash!)) return false;
    await saveSettings(settings.copyWith(clearPin: true));
    _locked = false;
    notifyListeners();
    return true;
  }

  bool unlock(String pin) {
    if (!settings.hasPin) {
      _locked = false;
      return true;
    }
    if (!verifyPin(pin, settings.pinSalt!, settings.pinHash!)) return false;
    _locked = false;
    notifyListeners();
    return true;
  }

  /// Menjalankan [kerja] (mis. memilih berkas atau membuka menu bagikan) tanpa
  /// mengunci aplikasi walau layar sempat ke latar belakang.
  Future<T> keepUnlockedDuring<T>(Future<T> Function() kerja) async {
    _lockSuspended++;
    try {
      return await kerja();
    } finally {
      _lockSuspended--;
    }
  }

  void lock() {
    if (!settings.hasPin || _lockSuspended > 0) return;
    _locked = true;
    notifyListeners();
  }

  // ------------------------------------------------------------ ekspor & pemulihan

  String exportCsv() => csv.exportCsv(txs, wallets, categories);

  String exportBackup() => encodeBackup(_d);

  /// Melempar [BackupFormatException] bila berkas tidak valid; data lama utuh.
  Future<void> restoreBackup(String json) async {
    final s = decodeBackup(json);
    await _mutasi(() => repo.replaceAll(s));
  }
}
