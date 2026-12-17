import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/csv.dart';
import 'package:minta/core/defaults.dart';
import 'package:minta/core/models.dart';

void main() {
  final wallets = defaultWallets();
  final cats = defaultCategories();

  test('baris pertama adalah header yang tetap', () {
    final out = exportCsv(const [], wallets, cats);
    expect(out.trim(), 'tanggal,jenis,kategori,dompet,ke_dompet,nominal,catatan');
  });

  test('pengeluaran ditulis dengan tanggal ISO, nama kategori dan dompet', () {
    final out = exportCsv([
      MoneyTx(id: 1, type: TxType.expense, amount: 18000, walletId: 3,
          categoryId: 1, date: DateTime(2026, 12, 5), note: 'Kopi'),
    ], wallets, cats);
    expect(out.split('\n')[1], '2026-12-05,pengeluaran,Makan & Minum,GoPay,,18000,Kopi');
  });

  test('transfer mengisi ke_dompet dan mengosongkan kategori', () {
    final out = exportCsv([
      MoneyTx(id: 1, type: TxType.transfer, amount: 100000, walletId: 2,
          toWalletId: 3, date: DateTime(2026, 12, 1)),
    ], wallets, cats);
    expect(out.split('\n')[1], '2026-12-01,transfer,,Rekening Bank,GoPay,100000,');
  });

  test('catatan dengan koma, tanda kutip, dan baris baru di-escape', () {
    final out = exportCsv([
      MoneyTx(id: 1, type: TxType.income, amount: 5000000, walletId: 2,
          categoryId: 11, date: DateTime(2026, 12, 25),
          note: 'Gaji, "bulan" ini\nlunas'),
    ], wallets, cats);
    expect(out, contains('"Gaji, ""bulan"" ini\nlunas"'));
  });

  test('urut dari tanggal terbaru dan memakai pemisah baris \\n', () {
    final out = exportCsv([
      MoneyTx(id: 1, type: TxType.expense, amount: 1000, walletId: 1, categoryId: 9, date: DateTime(2026, 12, 1)),
      MoneyTx(id: 2, type: TxType.expense, amount: 2000, walletId: 1, categoryId: 9, date: DateTime(2026, 12, 9)),
    ], wallets, cats);
    final baris = out.trim().split('\n');
    expect(baris[1], startsWith('2026-12-09'));
    expect(baris[2], startsWith('2026-12-01'));
  });

  test('sel yang diawali = + - @ diberi apostrof agar tidak jadi rumus di spreadsheet', () {
    final out = exportCsv([
      MoneyTx(id: 1, type: TxType.expense, amount: 1000, walletId: 1, categoryId: 9,
          date: DateTime(2026, 12, 1), note: '=HYPERLINK("x")'),
    ], wallets, cats);
    expect(out, contains("'=HYPERLINK"));
  });
}
