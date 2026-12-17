import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/backup.dart';
import 'package:minta/core/budget.dart';
import 'package:minta/core/models.dart';
import 'package:minta/core/settings.dart';
import 'package:minta/data/in_memory_repo.dart';
import 'package:minta/state/app_state.dart';

final _sekarang = DateTime(2026, 12, 17, 10);

Future<AppState> buat({Future<void> Function(InMemoryRepo)? siapkan}) async {
  final repo = InMemoryRepo();
  if (siapkan != null) await siapkan(repo);
  final s = AppState(repo, clock: () => _sekarang);
  await s.init();
  return s;
}

MoneyTx pengeluaran(int amount, {int wallet = 1, int? cat = 1, DateTime? date, String note = ''}) => MoneyTx(
    id: 0, type: TxType.expense, amount: amount, walletId: wallet, categoryId: cat,
    date: date ?? DateTime(2026, 12, 17), note: note);

void main() {
  group('memuat data', () {
    test('belum loaded sebelum init, loaded sesudahnya', () async {
      final s = AppState(InMemoryRepo(), clock: () => _sekarang);
      expect(s.loaded, isFalse);
      await s.init();
      expect(s.loaded, isTrue);
      expect(s.wallets, isNotEmpty);
    });

    test('transaksi diurutkan dari tanggal terbaru lalu id terbesar', () async {
      final s = await buat(siapkan: (r) async {
        await r.addTx(pengeluaran(1000, date: DateTime(2026, 12, 1)));
        await r.addTx(pengeluaran(2000, date: DateTime(2026, 12, 9)));
        await r.addTx(pengeluaran(3000, date: DateTime(2026, 12, 9)));
      });
      expect(s.txs.map((t) => t.amount), [3000, 2000, 1000]);
    });
  });

  group('saldo dan jatah harian', () {
    test('saldo dompet dan total mengikuti transaksi', () async {
      final s = await buat();
      await s.repo.updateWallet(s.wallets.first.copyWith(initialBalance: 1000000));
      await s.init();
      await s.addTx(pengeluaran(250000));
      expect(s.balanceOf(s.wallets.first), 750000);
      expect(s.totalBalance, 750000);
    });

    test('jatah harian = (saldo - tagihan - tabungan) / hari sampai gajian', () async {
      // 17 Des -> gajian tanggal 25: 8 hari
      final s = await buat();
      await s.repo.updateWallet(s.wallets.first.copyWith(initialBalance: 1000000));
      await s.saveSettings(s.settings.copyWith(paydayDay: 25, fixedBills: 200000, savings: 56000));
      await s.init();
      expect(s.allowance.daysLeft, 8);
      expect(s.allowance.perDay, (1000000 - 200000 - 56000) ~/ 8);
    });

    test('dompet yang tidak ikut jatah tidak dihitung', () async {
      final s = await buat();
      final w = await s.addWallet(const Wallet(id: 0, name: 'Tabungan', initialBalance: 5000000, countsInAllowance: false));
      expect(s.balanceOf(w), 5000000);
      expect(s.totalBalance, 0);
    });
  });

  group('mencatat transaksi', () {
    test('addTx menyimpan, memberi id, dan memberi tahu pendengar', () async {
      final s = await buat();
      var dipanggil = 0;
      s.addListener(() => dipanggil++);
      final hasil = await s.addTx(pengeluaran(18500, note: 'Kopi'));
      expect(hasil.tx.id, greaterThan(0));
      expect(s.txs.single.note, 'Kopi');
      expect(dipanggil, greaterThan(0));
    });

    test('nominal nol atau negatif ditolak', () async {
      final s = await buat();
      expect(() => s.addTx(pengeluaran(0)), throwsArgumentError);
      expect(() => s.addTx(pengeluaran(-5)), throwsArgumentError);
      expect(s.txs, isEmpty);
    });

    test('transfer ke dompet yang sama atau tanpa tujuan ditolak', () async {
      final s = await buat();
      MoneyTx tf(int? to) => MoneyTx(id: 0, type: TxType.transfer, amount: 1000, walletId: 1, toWalletId: to, date: DateTime(2026, 12, 17));
      expect(() => s.addTx(tf(1)), throwsArgumentError);
      expect(() => s.addTx(tf(null)), throwsArgumentError);
      await s.addTx(tf(3));
      expect(s.txs.single.toWalletId, 3);
    });

    test('transfer memindahkan saldo tanpa mengubah total jatah', () async {
      final s = await buat();
      await s.repo.updateWallet(s.wallets.first.copyWith(initialBalance: 100000));
      await s.init();
      await s.addTx(MoneyTx(id: 0, type: TxType.transfer, amount: 40000, walletId: 1, toWalletId: 3, date: DateTime(2026, 12, 17)));
      expect(s.balanceOf(s.wallets.firstWhere((w) => w.id == 1)), 60000);
      expect(s.balanceOf(s.wallets.firstWhere((w) => w.id == 3)), 40000);
      expect(s.totalBalance, 100000);
    });

    test('updateTx mengubah data', () async {
      final s = await buat();
      final a = (await s.addTx(pengeluaran(1000))).tx;
      await s.updateTx(a.copyWith(amount: 2500, note: 'Revisi'));
      expect(s.txs.single.amount, 2500);
      expect(s.txs.single.note, 'Revisi');
    });

    test('hapus lalu batalkan mengembalikan transaksi yang sama', () async {
      final s = await buat();
      final a = (await s.addTx(pengeluaran(1000, note: 'x'))).tx;
      final dihapus = await s.deleteTx(a.id);
      expect(s.txs, isEmpty);
      await s.restoreTx(dihapus!);
      expect(s.txs.single.id, a.id);
    });
  });

  group('anggaran dan peringatan', () {
    Future<AppState> dgnAnggaran() async {
      final s = await buat();
      await s.setBudget(const Budget(categoryId: 1, monthlyLimit: 100000));
      return s;
    }

    test('melewati 80% memberi peringatan sekali', () async {
      final s = await dgnAnggaran();
      expect((await s.addTx(pengeluaran(70000))).alerts, isEmpty);
      final a = (await s.addTx(pengeluaran(15000))).alerts;
      expect(a.single.level, BudgetLevel.warning);
      expect(a.single.category.id, 1);
      expect((await s.addTx(pengeluaran(1000))).alerts, isEmpty);
    });

    test('melewati 100% memberi peringatan lewat batas', () async {
      final s = await dgnAnggaran();
      await s.addTx(pengeluaran(90000));
      final a = (await s.addTx(pengeluaran(20000))).alerts;
      expect(a.map((e) => e.level), contains(BudgetLevel.over));
    });

    test('transaksi bulan lalu tidak memicu peringatan bulan ini', () async {
      final s = await dgnAnggaran();
      final a = (await s.addTx(pengeluaran(500000, date: DateTime(2026, 11, 20)))).alerts;
      expect(a, isEmpty);
    });

    test('pemasukan dan kategori tanpa anggaran tidak memicu peringatan', () async {
      final s = await dgnAnggaran();
      expect((await s.addTx(pengeluaran(900000, cat: 2))).alerts, isEmpty);
      final masuk = MoneyTx(id: 0, type: TxType.income, amount: 900000, walletId: 1, categoryId: 11, date: DateTime(2026, 12, 17));
      expect((await s.addTx(masuk)).alerts, isEmpty);
    });

    test('statusAnggaran melaporkan terpakai bulan ini', () async {
      final s = await dgnAnggaran();
      await s.addTx(pengeluaran(60000));
      await s.addTx(pengeluaran(99000, date: DateTime(2026, 11, 3)));
      final st = s.budgetStatusFor(s.budgets.single);
      expect(st.spent, 60000);
      expect(st.remaining, 40000);
    });
  });

  group('parser dan belajar', () {
    test('parse memakai dompet default dan tanggal sekarang', () async {
      final s = await buat();
      final p = s.parse('kopi 18rb gopay');
      expect(p.amount, 18000);
      expect(p.walletId, 3);
      expect(p.categoryId, 1);
      expect(p.date, DateTime(2026, 12, 17));
    });

    test('koreksi kategori dipelajari dan dipakai untuk kalimat berikutnya', () async {
      final s = await buat();
      expect(s.parse('starbucks 55rb').categoryId, isNull);
      expect(await s.learnFrom('Starbucks', 1), isTrue);
      expect(s.parse('starbucks 60rb').categoryId, 1);
      expect(s.settings.learned['starbucks'], 1);
    });

    test('catatan yang terlalu pendek tidak dipelajari', () async {
      final s = await buat();
      expect(await s.learnFrom('ab', 1), isFalse);
      expect(s.settings.learned, isEmpty);
    });
  });

  group('dompet', () {
    test('tambah, ubah, hapus', () async {
      final s = await buat();
      final w = await s.addWallet(const Wallet(id: 0, name: 'Celengan'));
      expect(s.wallets.any((x) => x.id == w.id), isTrue);
      await s.updateWallet(w.copyWith(name: 'Celengan Ayam'));
      expect(s.wallets.firstWhere((x) => x.id == w.id).name, 'Celengan Ayam');
      expect(await s.deleteWallet(w.id), isTrue);
      expect(s.wallets.any((x) => x.id == w.id), isFalse);
    });

    test('dompet yang dipakai tidak terhapus', () async {
      final s = await buat();
      await s.addTx(pengeluaran(1000));
      expect(await s.deleteWallet(1), isFalse);
      expect(s.wallets.any((x) => x.id == 1), isTrue);
    });

    test('dompet bernama kosong ditolak', () async {
      final s = await buat();
      expect(() => s.addWallet(const Wallet(id: 0, name: '  ')), throwsArgumentError);
    });
  });

  group('kunci PIN', () {
    test('tanpa PIN aplikasi tidak terkunci', () async {
      final s = await buat();
      expect(s.locked, isFalse);
      expect(s.settings.hasPin, isFalse);
    });

    test('setPin menyimpan hash, bukan PIN-nya', () async {
      final s = await buat();
      await s.setPin('1234');
      expect(s.settings.hasPin, isTrue);
      expect(s.settings.pinHash!.contains('1234'), isFalse);
      expect(s.locked, isFalse);
    });

    test('setPin menolak PIN yang bukan 4-6 angka', () async {
      final s = await buat();
      expect(() => s.setPin('12'), throwsArgumentError);
      expect(() => s.setPin('abcd'), throwsArgumentError);
    });

    test('setelah aplikasi dibuka ulang dalam keadaan terkunci sampai PIN benar', () async {
      final repo = InMemoryRepo();
      final a = AppState(repo, clock: () => _sekarang);
      await a.init();
      await a.setPin('4321');

      final b = AppState(repo, clock: () => _sekarang);
      await b.init();
      expect(b.locked, isTrue);
      expect(b.unlock('0000'), isFalse);
      expect(b.locked, isTrue);
      expect(b.unlock('4321'), isTrue);
      expect(b.locked, isFalse);
    });

    test('lock() mengunci lagi', () async {
      final s = await buat();
      await s.setPin('1234');
      s.lock();
      expect(s.locked, isTrue);
    });

    test('lock() diabaikan selama tindakan eksternal (pilih berkas, bagikan) berjalan', () async {
      final s = await buat();
      await s.setPin('1234');
      await s.keepUnlockedDuring(() async {
        s.lock();
        expect(s.locked, isFalse);
      });
      s.lock();
      expect(s.locked, isTrue);
    });

    test('keepUnlockedDuring membuka kunci lagi walau tindakannya gagal', () async {
      final s = await buat();
      await s.setPin('1234');
      await expectLater(
        s.keepUnlockedDuring<void>(() async => throw StateError('gagal')),
        throwsStateError,
      );
      s.lock();
      expect(s.locked, isTrue);
    });

    test('mematikan PIN butuh PIN yang benar', () async {
      final s = await buat();
      await s.setPin('1234');
      expect(await s.removePin('9999'), isFalse);
      expect(s.settings.hasPin, isTrue);
      expect(await s.removePin('1234'), isTrue);
      expect(s.settings.hasPin, isFalse);
    });
  });

  group('ekspor dan pemulihan', () {
    test('csv memuat transaksi, cadangan bisa dipulihkan ke aplikasi lain', () async {
      final s = await buat();
      await s.addTx(pengeluaran(18500, note: 'Kopi'));
      expect(s.exportCsv(), contains('2026-12-17,pengeluaran,Makan & Minum,Tunai,,18500,Kopi'));

      final json = s.exportBackup();
      final lain = await buat();
      await lain.restoreBackup(json);
      expect(lain.txs.single.note, 'Kopi');
      expect(lain.txs.single.amount, 18500);
    });

    test('berkas rusak ditolak dan data lama tidak berubah', () async {
      final s = await buat();
      await s.addTx(pengeluaran(1000));
      await expectLater(s.restoreBackup('bukan json'), throwsA(isA<BackupFormatException>()));
      expect(s.txs.length, 1);
    });

    test('pemulihan tidak menimpa PIN perangkat', () async {
      final s = await buat();
      await s.setPin('1234');
      final json = (await buat()).exportBackup();
      await s.restoreBackup(json);
      expect(s.settings.hasPin, isTrue);
    });
  });

  test('pengaturan tersimpan lewat saveSettings', () async {
    final s = await buat();
    await s.saveSettings(const AppSettings(paydayDay: 1, fixedBills: 123));
    expect(s.settings.paydayDay, 1);
    expect((await s.repo.load()).settings.fixedBills, 123);
  });
}
