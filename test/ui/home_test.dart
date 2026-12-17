import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/models.dart';

import 'harness.dart';

void main() {
  testWidgets('beranda menampilkan jatah aman hari ini dan sisa hari sampai gajian', (tester) async {
    await pumpMinta(tester);
    expect(find.text('Jatah aman hari ini'), findsOneWidget);
    expectJatah(tester, 'Rp 93.000');
    expect(find.text('8 hari lagi sampai gajian'), findsOneWidget);
  });

  testWidgets('saldo tiap dompet tampil', (tester) async {
    await pumpMinta(tester);
    expect(find.text('Tunai'), findsWidgets);
    expect(find.text('Rp 1.000.000'), findsWidgets);
  });

  testWidgets('keadaan kosong mengajak mencatat', (tester) async {
    await pumpMinta(tester);
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);
  });

  testWidgets('catatan terbaru tampil dengan catatan dan nominalnya', (tester) async {
    await pumpMinta(tester, setup: (r) async {
      await r.addTx(keluar(18500, 'Kopi'));
      await r.addTx(masuk(500000, 'Honor'));
    });
    expect(find.text('Terbaru'), findsOneWidget);
    expect(find.text('Kopi'), findsOneWidget);
    expect(find.text('-Rp 18.500'), findsOneWidget);
    expect(find.text('+Rp 500.000'), findsOneWidget);
  });

  testWidgets('saldo kurang dari tagihan: jatah nol dan ada penjelasan', (tester) async {
    await pumpMinta(tester, setup: (r) async {
      await r.addTx(keluar(900000, 'Laptop', cat: 3));
    });
    expectJatah(tester, 'Rp 0');
    expect(find.textContaining('belum cukup'), findsOneWidget);
  });

  testWidgets('menambah pengeluaran mengubah jatah', (tester) async {
    final h = await pumpMinta(tester);
    await h.state.addTx(keluar(18000, 'Kopi'));
    await tester.pumpAndSettle();
    // (1.000.000 - 18.000 - 200.000 - 56.000) / 8 = 90.750
    expectJatah(tester, 'Rp 90.750');
    expect(h.state.txs.single.type, TxType.expense);
  });
}
