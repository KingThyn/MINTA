import 'dart:convert';

import 'models.dart';
import 'settings.dart';
import 'snapshot.dart';

const backupVersion = 1;

class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _tipe(TxType t) => t.name;

TxType _parseTipe(Object? v, String where) {
  for (final t in TxType.values) {
    if (t.name == v) return t;
  }
  throw BackupFormatException('Jenis tidak dikenal di $where.');
}

/// Pin sengaja tidak ikut: berkas cadangan bisa dibagikan ke aplikasi lain.
String encodeBackup(Snapshot s) {
  final settings = s.settings.toMap()
    ..remove('pinHash')
    ..remove('pinSalt');
  return const JsonEncoder.withIndent('  ').convert({
    'app': 'minta',
    'version': backupVersion,
    'wallets': [
      for (final w in s.wallets)
        {
          'id': w.id,
          'name': w.name,
          'initialBalance': w.initialBalance,
          'aliases': w.aliases,
          'countsInAllowance': w.countsInAllowance,
        }
    ],
    'categories': [
      for (final c in s.categories)
        {'id': c.id, 'name': c.name, 'type': _tipe(c.type), 'keywords': c.keywords}
    ],
    'transactions': [
      for (final t in s.txs)
        {
          'id': t.id,
          'type': _tipe(t.type),
          'amount': t.amount,
          'walletId': t.walletId,
          'toWalletId': t.toWalletId,
          'categoryId': t.categoryId,
          'date': _iso(t.date),
          'note': t.note,
        }
    ],
    'budgets': [
      for (final b in s.budgets) {'categoryId': b.categoryId, 'monthlyLimit': b.monthlyLimit}
    ],
    'settings': settings,
  });
}

List<Map<String, dynamic>> _list(Map<String, dynamic> j, String key) {
  final v = j[key];
  if (v is! List) throw BackupFormatException('Bagian "$key" tidak ada di berkas.');
  return [
    for (final e in v)
      if (e is Map<String, dynamic>) e else throw BackupFormatException('Isi "$key" rusak.')
  ];
}

int _int(Map<String, dynamic> m, String key, String where) {
  final v = m[key];
  if (v is! num) throw BackupFormatException('Nilai "$key" di $where tidak valid.');
  return v.toInt();
}

String _str(Map<String, dynamic> m, String key, String where) {
  final v = m[key];
  if (v is! String) throw BackupFormatException('Nilai "$key" di $where tidak valid.');
  return v;
}

List<String> _strings(Object? v) =>
    v is List ? [for (final e in v) if (e is String) e] : const [];

Snapshot decodeBackup(String text) {
  final Object? raw;
  try {
    raw = jsonDecode(text);
  } on FormatException {
    throw BackupFormatException('Berkas bukan cadangan MINTA yang valid.');
  }
  if (raw is! Map<String, dynamic> || raw['app'] != 'minta') {
    throw BackupFormatException('Berkas ini bukan cadangan MINTA.');
  }
  final version = raw['version'];
  if (version is! int || version < 1) {
    throw BackupFormatException('Versi cadangan tidak dikenal.');
  }
  if (version > backupVersion) {
    throw BackupFormatException('Cadangan dibuat oleh MINTA yang lebih baru. Perbarui aplikasi dulu.');
  }

  final wallets = [
    for (final m in _list(raw, 'wallets'))
      Wallet(
        id: _int(m, 'id', 'dompet'),
        name: _str(m, 'name', 'dompet'),
        initialBalance: _int(m, 'initialBalance', 'dompet'),
        aliases: _strings(m['aliases']),
        countsInAllowance: m['countsInAllowance'] != false,
      )
  ];
  final categories = [
    for (final m in _list(raw, 'categories'))
      Category(
        id: _int(m, 'id', 'kategori'),
        name: _str(m, 'name', 'kategori'),
        type: _parseTipe(m['type'], 'kategori'),
        keywords: _strings(m['keywords']),
      )
  ];
  final walletIds = {for (final w in wallets) w.id};
  final categoryIds = {for (final c in categories) c.id};

  final txs = <MoneyTx>[];
  for (final m in _list(raw, 'transactions')) {
    final amount = _int(m, 'amount', 'transaksi');
    if (amount <= 0) throw BackupFormatException('Ada transaksi dengan nominal tidak valid.');
    final walletId = _int(m, 'walletId', 'transaksi');
    if (!walletIds.contains(walletId)) {
      throw BackupFormatException('Ada transaksi yang merujuk dompet yang tidak ada.');
    }
    final to = m['toWalletId'];
    if (to != null && (to is! num || !walletIds.contains(to.toInt()))) {
      throw BackupFormatException('Ada transfer ke dompet yang tidak ada.');
    }
    final cat = m['categoryId'];
    if (cat != null && (cat is! num || !categoryIds.contains(cat.toInt()))) {
      throw BackupFormatException('Ada transaksi dengan kategori yang tidak ada.');
    }
    final d = DateTime.tryParse(_str(m, 'date', 'transaksi'));
    if (d == null) throw BackupFormatException('Ada tanggal transaksi yang tidak valid.');
    txs.add(MoneyTx(
      id: _int(m, 'id', 'transaksi'),
      type: _parseTipe(m['type'], 'transaksi'),
      amount: amount,
      walletId: walletId,
      toWalletId: (to as num?)?.toInt(),
      categoryId: (cat as num?)?.toInt(),
      date: DateTime(d.year, d.month, d.day),
      note: (m['note'] as String?) ?? '',
    ));
  }

  final budgets = [
    for (final m in _list(raw, 'budgets'))
      Budget(
        categoryId: _int(m, 'categoryId', 'anggaran'),
        monthlyLimit: _int(m, 'monthlyLimit', 'anggaran'),
      )
  ];

  final st = raw['settings'];
  if (st is! Map<String, dynamic>) throw BackupFormatException('Bagian "settings" tidak ada di berkas.');

  return Snapshot(
    wallets: wallets,
    categories: categories,
    txs: txs,
    budgets: budgets,
    settings: AppSettings.fromMap({...st}..remove('pinHash')..remove('pinSalt')),
  );
}
