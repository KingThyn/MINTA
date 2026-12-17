import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/backup.dart';
import 'package:minta/core/defaults.dart';
import 'package:minta/core/models.dart';
import 'package:minta/core/settings.dart';
import 'package:minta/core/snapshot.dart';

Snapshot contoh() => Snapshot(
      wallets: [
        ...defaultWallets().take(2),
        const Wallet(id: 9, name: 'Tabungan', initialBalance: 250000, countsInAllowance: false, aliases: ['tab']),
      ],
      categories: defaultCategories(),
      txs: [
        MoneyTx(id: 1, type: TxType.expense, amount: 18500, walletId: 1, categoryId: 1,
            date: DateTime(2026, 12, 5), note: 'Kopi'),
        MoneyTx(id: 2, type: TxType.transfer, amount: 50000, walletId: 2, toWalletId: 9,
            date: DateTime(2026, 12, 6)),
      ],
      budgets: const [Budget(categoryId: 1, monthlyLimit: 800000)],
      settings: const AppSettings(
        paydayDay: 28, fixedBills: 1200000, savings: 300000,
        learned: {'starbucks': 1},
      ),
    );

void main() {
  test('cadangan lalu pulihkan menghasilkan data yang sama', () {
    final asli = contoh();
    final pulih = decodeBackup(encodeBackup(asli));

    expect(pulih.wallets.map((w) => w.name), asli.wallets.map((w) => w.name));
    expect(pulih.wallets[2].initialBalance, 250000);
    expect(pulih.wallets[2].countsInAllowance, false);
    expect(pulih.wallets[2].aliases, ['tab']);
    expect(pulih.categories.length, asli.categories.length);
    expect(pulih.categories.first.keywords, asli.categories.first.keywords);
    expect(pulih.txs.length, 2);
    expect(pulih.txs[0].date, DateTime(2026, 12, 5));
    expect(pulih.txs[0].note, 'Kopi');
    expect(pulih.txs[1].type, TxType.transfer);
    expect(pulih.txs[1].toWalletId, 9);
    expect(pulih.txs[1].categoryId, isNull);
    expect(pulih.budgets.single.monthlyLimit, 800000);
    expect(pulih.settings.paydayDay, 28);
    expect(pulih.settings.fixedBills, 1200000);
    expect(pulih.settings.learned, {'starbucks': 1});
  });

  test('berkas memuat nomor versi dan tanda aplikasi', () {
    final j = jsonDecode(encodeBackup(contoh())) as Map<String, dynamic>;
    expect(j['app'], 'minta');
    expect(j['version'], 1);
  });

  test('PIN tidak ikut tersimpan di berkas cadangan', () {
    final s = contoh();
    final dgnPin = Snapshot(
      wallets: s.wallets, categories: s.categories, txs: s.txs, budgets: s.budgets,
      settings: s.settings.copyWith(pinHash: 'abc', pinSalt: 'xyz'),
    );
    final teks = encodeBackup(dgnPin);
    expect(teks.contains('abc'), isFalse);
    expect(teks.contains('xyz'), isFalse);
    expect(decodeBackup(teks).settings.pinHash, isNull);
  });

  test('bukan JSON ditolak dengan BackupFormatException', () {
    expect(() => decodeBackup('halo bukan json'), throwsA(isA<BackupFormatException>()));
  });

  test('JSON milik aplikasi lain ditolak', () {
    expect(() => decodeBackup('{"app":"lain","version":1}'), throwsA(isA<BackupFormatException>()));
  });

  test('versi dari masa depan ditolak', () {
    expect(() => decodeBackup('{"app":"minta","version":99}'), throwsA(isA<BackupFormatException>()));
  });

  test('transaksi ke dompet yang tidak ada ditolak', () {
    final j = jsonDecode(encodeBackup(contoh())) as Map<String, dynamic>;
    (j['transactions'] as List).first['walletId'] = 777;
    expect(() => decodeBackup(jsonEncode(j)), throwsA(isA<BackupFormatException>()));
  });

  test('nominal nol atau negatif ditolak', () {
    final j = jsonDecode(encodeBackup(contoh())) as Map<String, dynamic>;
    (j['transactions'] as List).first['amount'] = -5;
    expect(() => decodeBackup(jsonEncode(j)), throwsA(isA<BackupFormatException>()));
  });

  test('bagian yang hilang ditolak', () {
    expect(() => decodeBackup('{"app":"minta","version":1}'), throwsA(isA<BackupFormatException>()));
  });
}
