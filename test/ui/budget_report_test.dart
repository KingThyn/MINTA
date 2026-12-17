import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/models.dart';
import 'package:minta/data/in_memory_repo.dart';

import 'harness.dart';

void main() {
  group('anggaran', () {
    testWidgets('mengatur batas kategori lewat dialog', (tester) async {
      final h = await pumpMinta(tester, setup: (r) async {
        await r.addTx(keluar(85000, 'Makan'));
      });
      await keTab(tester, 'Anggaran');
      await ketukTeks(tester, 'Makan & Minum');
      await ketik(tester, 'budget-limit', '100000');
      await ketukKunci(tester, 'budget-simpan');

      expect(h.state.budgets.single.monthlyLimit, 100000);
      expect(find.text('Rp 85.000 dari Rp 100.000'), findsOneWidget);
      expect(find.text('Sisa Rp 15.000'), findsOneWidget);
    });

    testWidgets('anggaran terlewati ditandai dan menunjukkan kelebihan', (tester) async {
      await pumpMinta(tester, setup: (r) async {
        await r.setBudget(const Budget(categoryId: 1, monthlyLimit: 100000));
        await r.addTx(keluar(110000, 'Traktir'));
      });
      await keTab(tester, 'Anggaran');
      expect(find.text('Lewat Rp 10.000'), findsOneWidget);
    });

    testWidgets('mengosongkan batas menghapus anggaran', (tester) async {
      final h = await pumpMinta(tester, setup: (r) async {
        await r.setBudget(const Budget(categoryId: 1, monthlyLimit: 100000));
      });
      await keTab(tester, 'Anggaran');
      await ketukTeks(tester, 'Makan & Minum');
      await ketukTeks(tester, 'Hapus anggaran');
      expect(h.state.budgets, isEmpty);
    });

    testWidgets('kategori tanpa anggaran mengajak mengatur', (tester) async {
      await pumpMinta(tester);
      await keTab(tester, 'Anggaran');
      expect(find.text('Belum diatur'), findsWidgets);
    });
  });

  group('laporan', () {
    Future<void> isi(InMemoryRepo r) async {
      await r.addTx(keluar(100000, 'Makan', cat: 1));
      await r.addTx(keluar(50000, 'Bensin', cat: 2, date: DateTime(2026, 12, 3)));
      await r.addTx(masuk(1000000, 'Honor', date: DateTime(2026, 12, 2)));
      await r.addTx(keluar(100000, 'Makan lalu', cat: 1, date: DateTime(2026, 11, 10)));
    }

    testWidgets('ringkasan bulan ini: pemasukan, pengeluaran, selisih', (tester) async {
      await pumpMinta(tester, setup: isi);
      await keTab(tester, 'Laporan');
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.text('Rp 1.000.000'), findsWidgets);
      expect(find.text('Rp 150.000'), findsWidgets);
      expect(find.text('Rp 850.000'), findsWidgets);
    });

    testWidgets('pengeluaran per kategori diurut dari terbesar dengan persen', (tester) async {
      await pumpMinta(tester, setup: isi);
      await keTab(tester, 'Laporan');
      expect(find.text('Makan & Minum'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(find.text('Transportasi'), findsOneWidget);
      expect(find.text('33%'), findsOneWidget);
    });

    testWidgets('dibandingkan dengan bulan lalu', (tester) async {
      await pumpMinta(tester, setup: isi);
      await keTab(tester, 'Laporan');
      expect(find.text('Naik 50% dari bulan lalu'), findsOneWidget);
    });

    testWidgets('pindah ke bulan sebelumnya', (tester) async {
      await pumpMinta(tester, setup: isi);
      await keTab(tester, 'Laporan');
      await ketukKunci(tester, 'bulan-sebelumnya');
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Rp 100.000'), findsWidgets);
    });

    testWidgets('tidak bisa maju melewati bulan ini', (tester) async {
      await pumpMinta(tester, setup: isi);
      await keTab(tester, 'Laporan');
      await ketukKunci(tester, 'bulan-berikutnya');
      expect(find.text('Desember 2026'), findsOneWidget);
    });

    testWidgets('bulan tanpa pengeluaran menampilkan pesan kosong', (tester) async {
      await pumpMinta(tester);
      await keTab(tester, 'Laporan');
      expect(find.textContaining('Belum ada pengeluaran'), findsOneWidget);
    });
  });
}
