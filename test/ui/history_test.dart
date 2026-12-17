import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minta/data/in_memory_repo.dart';

import 'harness.dart';

Future<void> isiRiwayat(InMemoryRepo r) async {
  await r.addTx(keluar(18500, 'Kopi'));
  await r.addTx(keluar(50000, 'Bensin', cat: 2, date: DateTime(2026, 12, 16)));
  await r.addTx(masuk(5000000, 'Gaji Desember', date: DateTime(2026, 12, 1)));
}

void main() {
  testWidgets('riwayat mengelompokkan per hari dengan penanda Hari ini dan Kemarin', (tester) async {
    await pumpMinta(tester, setup: isiRiwayat);
    await keTab(tester, 'Riwayat');
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Kemarin'), findsOneWidget);
    expect(find.text('Kopi'), findsOneWidget);
    expect(find.text('Bensin'), findsOneWidget);
    expect(find.text('Gaji Desember'), findsOneWidget);
  });

  testWidgets('pencarian menyaring berdasarkan catatan', (tester) async {
    await pumpMinta(tester, setup: isiRiwayat);
    await keTab(tester, 'Riwayat');
    await ketik(tester, 'cari', 'bensin');
    await tester.pumpAndSettle();
    expect(find.text('Bensin'), findsOneWidget);
    expect(find.text('Kopi'), findsNothing);
  });

  testWidgets('pencarian juga cocok dengan nama kategori', (tester) async {
    await pumpMinta(tester, setup: isiRiwayat);
    await keTab(tester, 'Riwayat');
    await ketik(tester, 'cari', 'transportasi');
    await tester.pumpAndSettle();
    expect(find.text('Bensin'), findsOneWidget);
    expect(find.text('Kopi'), findsNothing);
  });

  testWidgets('saringan jenis hanya menampilkan pemasukan', (tester) async {
    await pumpMinta(tester, setup: isiRiwayat);
    await keTab(tester, 'Riwayat');
    await ketukTeks(tester, 'Pemasukan');
    expect(find.text('Gaji Desember'), findsOneWidget);
    expect(find.text('Kopi'), findsNothing);
  });

  testWidgets('geser untuk hapus lalu Batalkan mengembalikan catatan', (tester) async {
    final h = await pumpMinta(tester, setup: isiRiwayat);
    await keTab(tester, 'Riwayat');
    await tester.drag(find.text('Kopi'), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Catatan dihapus'), findsOneWidget);
    expect(h.state.txs.any((t) => t.note == 'Kopi'), isFalse);

    await ketukTeks(tester, 'Batalkan');
    expect(h.state.txs.any((t) => t.note == 'Kopi'), isTrue);
    expect(find.text('Kopi'), findsOneWidget);
  });

  testWidgets('ketuk catatan membuka formulir ubah dan menyimpan perubahan', (tester) async {
    final h = await pumpMinta(tester, setup: isiRiwayat);
    await keTab(tester, 'Riwayat');
    await ketukTeks(tester, 'Kopi');
    expect(tester.widget<TextField>(find.byKey(const Key('form-nominal'))).controller!.text, '18.500');
    await ketik(tester, 'form-nominal', '25000');
    await ketukKunci(tester, 'form-simpan');
    expect(h.state.txs.firstWhere((t) => t.note == 'Kopi').amount, 25000);
    expect(find.text('-Rp 25.000'), findsOneWidget);
  });

  testWidgets('riwayat kosong menampilkan pesan', (tester) async {
    await pumpMinta(tester);
    await keTab(tester, 'Riwayat');
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);
  });
}
