import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/defaults.dart';
import 'package:minta/core/models.dart';
import 'package:minta/core/settings.dart';
import 'package:minta/core/snapshot.dart';
import 'package:minta/data/repo.dart';

/// Kontrak yang harus dipenuhi setiap implementasi [Repo].
void repoContract(String nama, Future<Repo> Function() buat) {
  group('Repo: $nama', () {
    late Repo repo;
    setUp(() async => repo = await buat());
    tearDown(() async => repo.close());

    MoneyTx tx({int amount = 10000, int walletId = 1, int? cat = 1, DateTime? date, String note = ''}) =>
        MoneyTx(id: 0, type: TxType.expense, amount: amount, walletId: walletId,
            categoryId: cat, date: date ?? DateTime(2026, 12, 5), note: note);

    test('data pertama berisi dompet dan kategori bawaan, tanpa transaksi', () async {
      final s = await repo.load();
      expect(s.wallets.map((w) => w.name), defaultWallets().map((w) => w.name));
      expect(s.categories.length, defaultCategories().length);
      expect(s.txs, isEmpty);
      expect(s.budgets, isEmpty);
      expect(s.settings.paydayDay, 25);
    });

    test('addTx memberi id baru yang berbeda dan menyimpan semua kolom', () async {
      final a = await repo.addTx(tx(note: 'Kopi'));
      final b = await repo.addTx(tx(amount: 5000));
      expect(a.id, isNot(b.id));
      expect(a.id, greaterThan(0));
      final s = await repo.load();
      final baca = s.txs.firstWhere((t) => t.id == a.id);
      expect(baca.amount, 10000);
      expect(baca.note, 'Kopi');
      expect(baca.date, DateTime(2026, 12, 5));
      expect(baca.categoryId, 1);
      expect(baca.type, TxType.expense);
    });

    test('transfer menyimpan dompet tujuan dan tanpa kategori', () async {
      final t = await repo.addTx(MoneyTx(id: 0, type: TxType.transfer, amount: 50000,
          walletId: 2, toWalletId: 3, date: DateTime(2026, 12, 6)));
      final baca = (await repo.load()).txs.single;
      expect(baca.id, t.id);
      expect(baca.toWalletId, 3);
      expect(baca.categoryId, isNull);
    });

    test('updateTx mengubah transaksi yang ada saja', () async {
      final a = await repo.addTx(tx());
      final b = await repo.addTx(tx(amount: 7000));
      await repo.updateTx(a.copyWith(amount: 99000, note: 'Revisi'));
      final s = await repo.load();
      expect(s.txs.firstWhere((t) => t.id == a.id).amount, 99000);
      expect(s.txs.firstWhere((t) => t.id == a.id).note, 'Revisi');
      expect(s.txs.firstWhere((t) => t.id == b.id).amount, 7000);
    });

    test('deleteTx menghapus, restoreTx mengembalikan dengan id yang sama', () async {
      final a = await repo.addTx(tx(note: 'Hapus aku'));
      await repo.deleteTx(a.id);
      expect((await repo.load()).txs, isEmpty);
      await repo.restoreTx(a);
      final s = await repo.load();
      expect(s.txs.single.id, a.id);
      expect(s.txs.single.note, 'Hapus aku');
    });

    test('id baru tidak menabrak id yang dikembalikan lewat restoreTx', () async {
      final a = await repo.addTx(tx());
      await repo.deleteTx(a.id);
      await repo.restoreTx(a);
      final b = await repo.addTx(tx());
      expect(b.id, isNot(a.id));
    });

    test('dompet: tambah, ubah, dan hapus bila belum dipakai', () async {
      final w = await repo.addWallet(const Wallet(id: 0, name: 'Tabungan', initialBalance: 100000, aliases: ['tab']));
      expect(w.id, greaterThan(0));
      await repo.updateWallet(w.copyWith(name: 'Tabungan Nikah', countsInAllowance: false));
      var s = await repo.load();
      final baca = s.wallets.firstWhere((x) => x.id == w.id);
      expect(baca.name, 'Tabungan Nikah');
      expect(baca.countsInAllowance, isFalse);
      expect(baca.aliases, ['tab']);
      expect(await repo.deleteWallet(w.id), isTrue);
      s = await repo.load();
      expect(s.wallets.any((x) => x.id == w.id), isFalse);
    });

    test('dompet yang sudah punya transaksi tidak bisa dihapus', () async {
      await repo.addTx(tx(walletId: 1));
      expect(await repo.deleteWallet(1), isFalse);
      expect((await repo.load()).wallets.any((w) => w.id == 1), isTrue);
    });

    test('dompet yang jadi tujuan transfer juga tidak bisa dihapus', () async {
      await repo.addTx(MoneyTx(id: 0, type: TxType.transfer, amount: 1000, walletId: 1,
          toWalletId: 3, date: DateTime(2026, 12, 1)));
      expect(await repo.deleteWallet(3), isFalse);
    });

    test('anggaran: set, ganti, dan hapus dengan batas 0', () async {
      await repo.setBudget(const Budget(categoryId: 1, monthlyLimit: 800000));
      await repo.setBudget(const Budget(categoryId: 2, monthlyLimit: 300000));
      await repo.setBudget(const Budget(categoryId: 1, monthlyLimit: 900000));
      var s = await repo.load();
      expect(s.budgets.length, 2);
      expect(s.budgets.firstWhere((b) => b.categoryId == 1).monthlyLimit, 900000);
      await repo.setBudget(const Budget(categoryId: 2, monthlyLimit: 0));
      s = await repo.load();
      expect(s.budgets.map((b) => b.categoryId), [1]);
    });

    test('pengaturan tersimpan lengkap, termasuk aturan hasil belajar dan PIN', () async {
      await repo.saveSettings(const AppSettings(
          paydayDay: 1, fixedBills: 500000, savings: 200000,
          learned: {'starbucks': 1}, pinHash: 'h', pinSalt: 's'));
      final st = (await repo.load()).settings;
      expect(st.paydayDay, 1);
      expect(st.fixedBills, 500000);
      expect(st.savings, 200000);
      expect(st.learned, {'starbucks': 1});
      expect(st.hasPin, isTrue);
    });

    test('replaceAll mengganti seluruh data dan mempertahankan PIN lokal', () async {
      await repo.saveSettings(const AppSettings(pinHash: 'h', pinSalt: 's'));
      await repo.addTx(tx(note: 'lama'));
      await repo.replaceAll(Snapshot(
        wallets: const [Wallet(id: 5, name: 'Baru')],
        categories: const [Category(id: 7, name: 'Satu', type: TxType.expense)],
        txs: [MoneyTx(id: 3, type: TxType.expense, amount: 1234, walletId: 5, categoryId: 7, date: DateTime(2026, 1, 2))],
        budgets: const [Budget(categoryId: 7, monthlyLimit: 5000)],
        settings: const AppSettings(paydayDay: 10),
      ));
      final s = await repo.load();
      expect(s.wallets.single.name, 'Baru');
      expect(s.categories.single.id, 7);
      expect(s.txs.single.amount, 1234);
      expect(s.txs.single.id, 3);
      expect(s.budgets.single.monthlyLimit, 5000);
      expect(s.settings.paydayDay, 10);
      expect(s.settings.hasPin, isTrue);
      final baru = await repo.addTx(MoneyTx(id: 0, type: TxType.expense, amount: 1,
          walletId: 5, categoryId: 7, date: DateTime(2026, 1, 3)));
      expect(baru.id, greaterThan(3));
    });
  });
}
