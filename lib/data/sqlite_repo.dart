import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../core/defaults.dart';
import '../core/models.dart';
import '../core/settings.dart';
import '../core/snapshot.dart';
import 'repo.dart';

/// Penyimpanan permanen di SQLite pada perangkat. Tanpa jaringan, tanpa akun.
class SqliteRepo implements Repo {
  SqliteRepo._(this._db);
  final Database _db;

  static const _schemaVersion = 1;

  /// Membuka basis data memakai [factory] mana pun (sqflite biasa atau ffi untuk tes).
  static Future<SqliteRepo> open(DatabaseFactory factory, String path) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onCreate: _create,
      ),
    );
    return SqliteRepo._(db);
  }

  /// Basis data aplikasi di folder privat aplikasi.
  static Future<SqliteRepo> openDefault() async {
    final dir = await getDatabasesPath();
    return open(databaseFactory, '$dir/minta.db');
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        initial_balance INTEGER NOT NULL DEFAULT 0,
        aliases TEXT NOT NULL DEFAULT '[]',
        counts_in_allowance INTEGER NOT NULL DEFAULT 1
      )''');
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        keywords TEXT NOT NULL DEFAULT '[]'
      )''');
    await db.execute('''
      CREATE TABLE txs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        wallet_id INTEGER NOT NULL,
        to_wallet_id INTEGER,
        category_id INTEGER,
        date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )''');
    await db.execute('CREATE INDEX idx_txs_date ON txs(date)');
    await db.execute('''
      CREATE TABLE budgets (
        category_id INTEGER PRIMARY KEY,
        monthly_limit INTEGER NOT NULL
      )''');
    await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');

    final batch = db.batch();
    for (final w in defaultWallets()) {
      batch.insert('wallets', _walletRow(w, withId: true));
    }
    for (final c in defaultCategories()) {
      batch.insert('categories', _categoryRow(c));
    }
    await batch.commit(noResult: true);
  }

  // ------------------------------------------------------------ pemetaan baris

  static Map<String, Object?> _walletRow(Wallet w, {required bool withId}) => {
        if (withId) 'id': w.id,
        'name': w.name,
        'initial_balance': w.initialBalance,
        'aliases': jsonEncode(w.aliases),
        'counts_in_allowance': w.countsInAllowance ? 1 : 0,
      };

  static Map<String, Object?> _categoryRow(Category c) => {
        'id': c.id,
        'name': c.name,
        'type': c.type.name,
        'keywords': jsonEncode(c.keywords),
      };

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Map<String, Object?> _txRow(MoneyTx t, {required bool withId}) => {
        if (withId) 'id': t.id,
        'type': t.type.name,
        'amount': t.amount,
        'wallet_id': t.walletId,
        'to_wallet_id': t.toWalletId,
        'category_id': t.categoryId,
        'date': _iso(t.date),
        'note': t.note,
      };

  static TxType _type(Object? v) =>
      TxType.values.firstWhere((t) => t.name == v, orElse: () => TxType.expense);

  static List<String> _strings(Object? v) {
    try {
      final d = jsonDecode(v as String);
      return d is List ? [for (final e in d) if (e is String) e] : const [];
    } catch (_) {
      return const [];
    }
  }

  static MoneyTx _tx(Map<String, Object?> r) {
    final d = DateTime.parse(r['date'] as String);
    return MoneyTx(
      id: r['id'] as int,
      type: _type(r['type']),
      amount: r['amount'] as int,
      walletId: r['wallet_id'] as int,
      toWalletId: r['to_wallet_id'] as int?,
      categoryId: r['category_id'] as int?,
      date: DateTime(d.year, d.month, d.day),
      note: r['note'] as String,
    );
  }

  // ------------------------------------------------------------ Repo

  @override
  Future<Snapshot> load() async {
    final w = await _db.query('wallets', orderBy: 'id');
    final c = await _db.query('categories', orderBy: 'id');
    final t = await _db.query('txs', orderBy: 'date DESC, id DESC');
    final b = await _db.query('budgets', orderBy: 'category_id');
    return Snapshot(
      wallets: [
        for (final r in w)
          Wallet(
            id: r['id'] as int,
            name: r['name'] as String,
            initialBalance: r['initial_balance'] as int,
            aliases: _strings(r['aliases']),
            countsInAllowance: (r['counts_in_allowance'] as int) != 0,
          )
      ],
      categories: [
        for (final r in c)
          Category(
            id: r['id'] as int,
            name: r['name'] as String,
            type: _type(r['type']),
            keywords: _strings(r['keywords']),
          )
      ],
      txs: [for (final r in t) _tx(r)],
      budgets: [
        for (final r in b)
          Budget(categoryId: r['category_id'] as int, monthlyLimit: r['monthly_limit'] as int)
      ],
      settings: await _loadSettings(_db),
    );
  }

  static Future<AppSettings> _loadSettings(DatabaseExecutor db) async {
    final rows = await db.query('settings', where: 'key = ?', whereArgs: ['app']);
    if (rows.isEmpty) return const AppSettings();
    try {
      final m = jsonDecode(rows.first['value'] as String);
      return m is Map<String, dynamic> ? AppSettings.fromMap(m) : const AppSettings();
    } catch (_) {
      return const AppSettings();
    }
  }

  static Future<void> _writeSettings(DatabaseExecutor db, AppSettings s) =>
      db.insert('settings', {'key': 'app', 'value': jsonEncode(s.toMap())},
          conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<MoneyTx> addTx(MoneyTx tx) async {
    final id = await _db.insert('txs', _txRow(tx, withId: false));
    return tx.copyWith(id: id);
  }

  @override
  Future<void> updateTx(MoneyTx tx) async {
    await _db.update('txs', _txRow(tx, withId: false), where: 'id = ?', whereArgs: [tx.id]);
  }

  @override
  Future<void> deleteTx(int id) async {
    await _db.delete('txs', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> restoreTx(MoneyTx tx) async {
    await _db.insert('txs', _txRow(tx, withId: true), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Wallet> addWallet(Wallet w) async {
    final id = await _db.insert('wallets', _walletRow(w, withId: false));
    return Wallet(
      id: id,
      name: w.name,
      initialBalance: w.initialBalance,
      aliases: w.aliases,
      countsInAllowance: w.countsInAllowance,
    );
  }

  @override
  Future<void> updateWallet(Wallet w) async {
    await _db.update('wallets', _walletRow(w, withId: false), where: 'id = ?', whereArgs: [w.id]);
  }

  @override
  Future<bool> deleteWallet(int id) async {
    final dipakai = Sqflite.firstIntValue(await _db.rawQuery(
        'SELECT COUNT(*) FROM txs WHERE wallet_id = ? OR to_wallet_id = ?', [id, id]));
    if ((dipakai ?? 0) > 0) return false;
    await _db.delete('wallets', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  @override
  Future<void> setBudget(Budget b) async {
    if (b.monthlyLimit <= 0) {
      await _db.delete('budgets', where: 'category_id = ?', whereArgs: [b.categoryId]);
      return;
    }
    await _db.insert(
      'budgets',
      {'category_id': b.categoryId, 'monthly_limit': b.monthlyLimit},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveSettings(AppSettings s) => _writeSettings(_db, s);

  @override
  Future<void> replaceAll(Snapshot s) async {
    await _db.transaction((txn) async {
      final lama = await _loadSettings(txn);
      await txn.delete('txs');
      await txn.delete('budgets');
      await txn.delete('wallets');
      await txn.delete('categories');
      for (final w in s.wallets) {
        await txn.insert('wallets', _walletRow(w, withId: true));
      }
      for (final c in s.categories) {
        await txn.insert('categories', _categoryRow(c));
      }
      for (final t in s.txs) {
        await txn.insert('txs', _txRow(t, withId: true));
      }
      for (final b in s.budgets) {
        await txn.insert('budgets', {'category_id': b.categoryId, 'monthly_limit': b.monthlyLimit});
      }
      await _writeSettings(
        txn,
        s.settings.copyWith(pinHash: lama.pinHash, pinSalt: lama.pinSalt),
      );
    });
  }

  @override
  Future<void> close() => _db.close();
}
