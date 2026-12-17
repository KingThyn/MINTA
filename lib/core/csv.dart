import 'models.dart';

const csvHeader = 'tanggal,jenis,kategori,dompet,ke_dompet,nominal,catatan';

String _jenis(TxType t) => switch (t) {
      TxType.expense => 'pengeluaran',
      TxType.income => 'pemasukan',
      TxType.transfer => 'transfer',
    };

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _cell(String s) {
  var v = s;
  // Cegah injeksi rumus saat dibuka di Excel / Google Sheets.
  if (v.isNotEmpty && '=+-@'.contains(v[0])) v = "'$v";
  if (v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r')) {
    v = '"${v.replaceAll('"', '""')}"';
  }
  return v;
}

/// Ekspor transaksi ke CSV, terbaru di atas.
String exportCsv(List<MoneyTx> txs, List<Wallet> wallets, List<Category> categories) {
  final dompet = {for (final w in wallets) w.id: w.name};
  final kategori = {for (final c in categories) c.id: c.name};
  final urut = [...txs]..sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.id.compareTo(a.id);
    });
  final sb = StringBuffer()..write(csvHeader)..write('\n');
  for (final t in urut) {
    sb
      ..write(_iso(t.date))
      ..write(',')
      ..write(_jenis(t.type))
      ..write(',')
      ..write(_cell(t.categoryId == null ? '' : (kategori[t.categoryId] ?? '')))
      ..write(',')
      ..write(_cell(dompet[t.walletId] ?? ''))
      ..write(',')
      ..write(_cell(t.toWalletId == null ? '' : (dompet[t.toWalletId] ?? '')))
      ..write(',')
      ..write(t.amount)
      ..write(',')
      ..write(_cell(t.note))
      ..write('\n');
  }
  return sb.toString();
}
