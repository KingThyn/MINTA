import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/models.dart';

import 'harness.dart';

Future<void> bukaPengaturan(WidgetTester tester) => ketukKunci(tester, 'btn-pengaturan');
Future<void> bukaDompet(WidgetTester tester) => ketukKunci(tester, 'btn-dompet');

void main() {
  group('pengaturan', () {
    testWidgets('mengubah tanggal gajian dan tagihan mengubah jatah di beranda', (tester) async {
      final h = await pumpMinta(tester);
      await bukaPengaturan(tester);
      await ketik(tester, 'set-payday', '1');
      await ketik(tester, 'set-bills', '500000');
      await ketukKunci(tester, 'set-simpan');

      expect(h.state.settings.paydayDay, 1);
      expect(h.state.settings.fixedBills, 500000);
      // 17 Des -> 1 Jan = 15 hari; (1.000.000 - 500.000 - 56.000) / 15 = 29.600
      expect(find.text('15 hari lagi sampai gajian'), findsOneWidget);
      expectJatah(tester, 'Rp 29.600');
    });

    testWidgets('tanggal gajian di luar 1-31 ditolak dengan pesan', (tester) async {
      final h = await pumpMinta(tester);
      await bukaPengaturan(tester);
      await ketik(tester, 'set-payday', '40');
      await ketukKunci(tester, 'set-simpan');
      expect(find.text('Isi tanggal 1 sampai 31'), findsOneWidget);
      expect(h.state.settings.paydayDay, 25);
    });

    testWidgets('mengaktifkan PIN', (tester) async {
      final h = await pumpMinta(tester);
      await bukaPengaturan(tester);
      await ketukKunci(tester, 'set-pin');
      await ketik(tester, 'pin-baru', '2468');
      await ketik(tester, 'pin-ulang', '2468');
      await ketukTeks(tester, 'Aktifkan');
      expect(h.state.settings.hasPin, isTrue);
    });

    testWidgets('PIN yang tidak sama ditolak', (tester) async {
      final h = await pumpMinta(tester);
      await bukaPengaturan(tester);
      await ketukKunci(tester, 'set-pin');
      await ketik(tester, 'pin-baru', '2468');
      await ketik(tester, 'pin-ulang', '1111');
      await ketukTeks(tester, 'Aktifkan');
      expect(find.text('PIN tidak sama'), findsOneWidget);
      expect(h.state.settings.hasPin, isFalse);
    });

    testWidgets('ekspor CSV dibagikan sebagai berkas', (tester) async {
      final h = await pumpMinta(tester, setup: (r) async => r.addTx(keluar(18500, 'Kopi')));
      await bukaPengaturan(tester);
      await ketukTeks(tester, 'Ekspor CSV');
      final f = h.io.shared.single;
      expect(f.fileName, 'minta-transaksi-2026-12-17.csv');
      expect(f.content, contains('tanggal,jenis,kategori,dompet,ke_dompet,nominal,catatan'));
      expect(f.content, contains('Kopi'));
    });

    testWidgets('cadangan JSON dibagikan sebagai berkas', (tester) async {
      final h = await pumpMinta(tester);
      await bukaPengaturan(tester);
      await ketukTeks(tester, 'Cadangkan data');
      final f = h.io.shared.single;
      expect(f.fileName, 'minta-cadangan-2026-12-17.json');
      expect(f.content, contains('"app": "minta"'));
    });

    testWidgets('pulihkan dari cadangan setelah konfirmasi', (tester) async {
      final sumber = await pumpMinta(tester, setup: (r) async => r.addTx(keluar(77000, 'Dari cadangan')));
      final json = sumber.state.exportBackup();

      final h = await pumpMinta(tester);
      h.io.nextPick = json;
      await bukaPengaturan(tester);
      await ketukTeks(tester, 'Pulihkan dari cadangan');
      expect(find.text('Ganti semua data?'), findsOneWidget);
      await ketukTeks(tester, 'Pulihkan');
      expect(h.state.txs.single.note, 'Dari cadangan');
    });

    testWidgets('berkas cadangan rusak ditolak dengan pesan dan data aman', (tester) async {
      final h = await pumpMinta(tester, setup: (r) async => r.addTx(keluar(1000, 'Tetap ada')));
      h.io.nextPick = 'sampah bukan json';
      await bukaPengaturan(tester);
      await ketukTeks(tester, 'Pulihkan dari cadangan');
      // berkas rusak ditolak sebelum sempat meminta konfirmasi
      expect(find.text('Ganti semua data?'), findsNothing);
      expect(find.text('Berkas bukan cadangan MINTA yang valid.'), findsOneWidget);
      expect(h.state.txs.single.note, 'Tetap ada');
    });

    testWidgets('menjelaskan bahwa data hanya ada di HP ini', (tester) async {
      await pumpMinta(tester);
      await bukaPengaturan(tester);
      await gulirKe(tester, find.textContaining('hanya ada di HP ini'));
      expect(find.textContaining('hanya ada di HP ini'), findsOneWidget);
    });
  });

  group('dompet', () {
    testWidgets('daftar dompet menampilkan saldo', (tester) async {
      await pumpMinta(tester);
      await bukaDompet(tester);
      expect(find.text('GoPay'), findsOneWidget);
      expect(find.text('Rp 1.000.000'), findsWidgets);
    });

    testWidgets('menambah dompet dengan saldo awal', (tester) async {
      final h = await pumpMinta(tester);
      await bukaDompet(tester);
      await ketukTeks(tester, 'Tambah dompet');
      await ketik(tester, 'dompet-nama', 'Celengan');
      await ketik(tester, 'dompet-saldo', '250000');
      await ketukKunci(tester, 'dompet-simpan');
      final w = h.state.wallets.firstWhere((x) => x.name == 'Celengan');
      expect(h.state.balanceOf(w), 250000);
      expect(find.text('Celengan'), findsOneWidget);
    });

    testWidgets('mengubah saldo = menyesuaikan ke saldo sebenarnya', (tester) async {
      final h = await pumpMinta(tester, setup: (r) async => r.addTx(keluar(100000, 'Belanja', cat: 3)));
      await bukaDompet(tester);
      await ketukTeks(tester, 'Tunai');
      await ketik(tester, 'dompet-saldo', '750000');
      await ketukKunci(tester, 'dompet-simpan');
      expect(h.state.balanceOf(h.state.wallets.first), 750000);
    });

    testWidgets('dompet yang sudah dipakai tidak bisa dihapus', (tester) async {
      final h = await pumpMinta(tester, setup: (r) async => r.addTx(keluar(1000, 'x')));
      await bukaDompet(tester);
      await ketukTeks(tester, 'Tunai');
      await ketukTeks(tester, 'Hapus dompet');
      expect(find.textContaining('masih punya catatan'), findsOneWidget);
      expect(h.state.wallets.any((w) => w.name == 'Tunai'), isTrue);
    });

    testWidgets('dompet kosong bisa dihapus', (tester) async {
      final h = await pumpMinta(tester);
      await bukaDompet(tester);
      await ketukTeks(tester, 'OVO');
      await ketukTeks(tester, 'Hapus dompet');
      expect(h.state.wallets.any((w) => w.name == 'OVO'), isFalse);
    });

    testWidgets('transfer antar dompet memindahkan saldo', (tester) async {
      final h = await pumpMinta(tester);
      await bukaDompet(tester);
      await ketukTeks(tester, 'Transfer');
      await ketik(tester, 'tf-nominal', '300000');
      await ketukTeks(tester, 'Pindahkan');
      final t = h.state.txs.single;
      expect(t.type, TxType.transfer);
      expect(t.amount, 300000);
      expect(h.state.balanceOf(h.state.wallets[0]), 700000);
      expect(h.state.balanceOf(h.state.wallets[1]), 300000);
    });

    testWidgets('transfer tanpa nominal tidak diproses', (tester) async {
      final h = await pumpMinta(tester);
      await bukaDompet(tester);
      await ketukTeks(tester, 'Transfer');
      await ketukTeks(tester, 'Pindahkan');
      expect(find.text('Isi nominal'), findsOneWidget);
      expect(h.state.txs, isEmpty);
    });
  });
}
