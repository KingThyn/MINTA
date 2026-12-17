import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minta/core/models.dart';

import 'harness.dart';

Future<void> bukaCatat(WidgetTester tester) => ketukKunci(tester, 'fab-catat');

ElevatedButton? _simpan(WidgetTester tester) {
  final f = find.byKey(const Key('btn-simpan'));
  if (f.evaluate().isEmpty) return null;
  return tester.widget<ElevatedButton>(f);
}

void main() {
  testWidgets('"kopi 18rb gopay" terbaca: nominal, kategori, dompet, tanggal', (tester) async {
    await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'kopi 18rb gopay');
    final preview = find.byKey(const Key('preview'));
    expect(find.descendant(of: preview, matching: find.text('Rp 18.000')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('Makan & Minum')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('GoPay')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('Hari ini')), findsOneWidget);
  });

  testWidgets('Simpan menyimpan, menutup lembar, dan memperbarui beranda', (tester) async {
    final h = await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'kopi 18rb gopay');
    await ketukKunci(tester, 'btn-simpan');

    expect(find.byKey(const Key('quick-input')), findsNothing);
    final t = h.state.txs.single;
    expect(t.amount, 18000);
    expect(t.walletId, 3);
    expect(t.categoryId, 1);
    expect(t.note, 'Kopi');
    expect(find.text('Kopi'), findsOneWidget);
  });

  testWidgets('tanpa nominal, Simpan nonaktif', (tester) async {
    await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'kopi');
    expect(find.text('Nominal belum terbaca'), findsOneWidget);
    expect(_simpan(tester)!.onPressed, isNull);
  });

  testWidgets('merchant tak dikenal: harus pilih kategori, lalu dipelajari', (tester) async {
    final h = await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'starbucks 55rb');
    expect(find.text('Pilih kategori'), findsOneWidget);
    expect(_simpan(tester)!.onPressed, isNull);

    await ketukKunci(tester, 'chip-kategori');
    await ketukTeks(tester, 'Makan & Minum');
    expect(_simpan(tester)!.onPressed, isNotNull);
    await ketukKunci(tester, 'btn-simpan');

    expect(h.state.txs.single.categoryId, 1);
    expect(h.state.settings.learned['starbucks'], 1);

    // kalimat berikutnya langsung dikenali
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'starbucks 60rb');
    expect(find.text('Pilih kategori'), findsNothing);
  });

  testWidgets('isi saldo menjadi transfer dari dompet default ke dompet tujuan', (tester) async {
    final h = await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'topup gopay 50rb');
    expect(find.descendant(of: find.byKey(const Key('preview')), matching: find.text('Tunai → GoPay')), findsOneWidget);
    await ketukKunci(tester, 'btn-simpan');
    final t = h.state.txs.single;
    expect(t.type, TxType.transfer);
    expect(t.walletId, 1);
    expect(t.toWalletId, 3);
    expect(t.amount, 50000);
  });

  testWidgets('gajian terbaca sebagai pemasukan kategori Gaji', (tester) async {
    final h = await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'gajian 5jt bca');
    expect(find.descendant(of: find.byKey(const Key('preview')), matching: find.text('Gaji')), findsOneWidget);
    await ketukKunci(tester, 'btn-simpan');
    final t = h.state.txs.single;
    expect(t.type, TxType.income);
    expect(t.amount, 5000000);
    expect(t.walletId, 2);
  });

  testWidgets('jenis bisa diganti lewat pilihan Pemasukan', (tester) async {
    final h = await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'titipan 200rb');
    await ketukTeks(tester, 'Pemasukan');
    await ketukKunci(tester, 'chip-kategori');
    await ketukTeks(tester, 'Pemasukan Lain');
    await ketukKunci(tester, 'btn-simpan');
    expect(h.state.txs.single.type, TxType.income);
    expect(h.state.txs.single.categoryId, 15);
  });

  testWidgets('melewati 80% anggaran memunculkan peringatan', (tester) async {
    final h = await pumpMinta(tester, setup: (r) async {
      await r.setBudget(const Budget(categoryId: 1, monthlyLimit: 100000));
      await r.addTx(keluar(70000, 'Makan siang'));
    });
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'makan 15rb');
    await ketukKunci(tester, 'btn-simpan');
    expect(find.textContaining('hampir habis'), findsOneWidget);
    expect(find.textContaining('Makan & Minum'), findsWidgets);
    expect(h.state.txs.length, 2);
  });

  testWidgets('"Form lengkap" membuka formulir terisi dari kalimat', (tester) async {
    await pumpMinta(tester);
    await bukaCatat(tester);
    await ketik(tester, 'quick-input', 'bensin 50rb');
    await ketukTeks(tester, 'Form lengkap');
    expect(find.byKey(const Key('form-nominal')), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('form-nominal'))).controller!.text, '50.000');
  });
}
