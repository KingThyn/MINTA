import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/budget.dart';
import '../core/date_utils.dart';
import '../core/models.dart';
import '../core/rupiah.dart';
import '../state/app_state.dart';
import 'theme.dart';

/// Kolom nominal: hanya angka, otomatis diberi titik ribuan.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    if (digits.isEmpty) return const TextEditingValue();
    final teks = formatAngka(int.parse(digits));
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: teks.length));
  }
}

String angkaUntukField(int nilai) => nilai <= 0 ? '' : formatAngka(nilai);

/// Isi kolom nominal; null bila kosong.
int? bacaNominal(String teks) {
  final d = teks.replaceAll(RegExp(r'\D'), '');
  return d.isEmpty ? null : int.parse(d);
}

String labelHari(DateTime d, DateTime today) {
  final t = dateOnly(today);
  final x = dateOnly(d);
  final selisih = DateTime.utc(t.year, t.month, t.day).difference(DateTime.utc(x.year, x.month, x.day)).inDays;
  if (selisih == 0) return 'Hari ini';
  if (selisih == 1) return 'Kemarin';
  return formatTanggal(x);
}

String isoTanggal(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

IconData ikonKategori(String? nama) => switch (nama) {
      'Makan & Minum' => Icons.restaurant,
      'Transportasi' => Icons.directions_bus_outlined,
      'Belanja' => Icons.shopping_bag_outlined,
      'Tagihan' => Icons.receipt_long_outlined,
      'Hiburan' => Icons.movie_outlined,
      'Kesehatan' => Icons.favorite_border,
      'Pendidikan' => Icons.school_outlined,
      'Rumah' => Icons.home_outlined,
      'Gaji' => Icons.payments_outlined,
      'Bonus' => Icons.card_giftcard,
      'Usaha' => Icons.storefront_outlined,
      'Hadiah' => Icons.redeem,
      'Pemasukan Lain' => Icons.add_card,
      _ => Icons.category_outlined,
    };

String namaJenis(TxType t) => switch (t) {
      TxType.expense => 'Pengeluaran',
      TxType.income => 'Pemasukan',
      TxType.transfer => 'Transfer',
    };

/// Pilihan Pengeluaran / Pemasukan / Transfer. Memakai Wrap agar tidak
/// meluap pada layar sempit atau huruf besar.
class JenisPicker extends StatelessWidget {
  const JenisPicker({super.key, required this.nilai, required this.onChanged});

  final TxType nilai;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final j in TxType.values)
          ChoiceChip(
            label: Text(namaJenis(j)),
            selected: nilai == j,
            onSelected: (_) => onChanged(j),
          ),
      ],
    );
  }
}

/// Satu baris catatan: dipakai di beranda dan riwayat.
class TxTile extends StatelessWidget {
  const TxTile({super.key, required this.tx, required this.state, this.onTap});

  final MoneyTx tx;
  final AppState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kategori = state.categoryById(tx.categoryId);
    final dari = state.walletById(tx.walletId)?.name ?? '?';
    final ke = state.walletById(tx.toWalletId)?.name;
    final judul = tx.note.isNotEmpty
        ? tx.note
        : (tx.type == TxType.transfer ? 'Transfer' : (kategori?.name ?? 'Tanpa kategori'));
    final sub = tx.type == TxType.transfer
        ? '$dari → ${ke ?? '?'}'
        : '${kategori?.name ?? 'Tanpa kategori'} · $dari';
    final (teks, warna) = switch (tx.type) {
      TxType.expense => ('-${formatRupiah(tx.amount)}', scheme.expense),
      TxType.income => ('+${formatRupiah(tx.amount)}', scheme.income),
      TxType.transfer => (formatRupiah(tx.amount), scheme.onSurfaceVariant),
    };
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        child: Icon(tx.type == TxType.transfer ? Icons.swap_horiz : ikonKategori(kategori?.name)),
      ),
      title: Text(judul, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(teks, style: TextStyle(color: warna, fontWeight: FontWeight.w700, fontSize: 14)),
    );
  }
}

Future<int?> pilihKategori(
  BuildContext context, {
  required List<Category> categories,
  required TxType type,
  int? selectedId,
}) {
  final daftar = categories.where((c) => c.type == type).toList();
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in daftar)
              ListTile(
                leading: Icon(ikonKategori(c.name)),
                title: Text(c.name),
                trailing: c.id == selectedId ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, c.id),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<int?> pilihDompet(
  BuildContext context, {
  required List<Wallet> wallets,
  int? selectedId,
  int? excludeId,
}) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final w in wallets.where((w) => w.id != excludeId))
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(w.name),
                trailing: w.id == selectedId ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, w.id),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<DateTime?> pilihTanggal(BuildContext context, DateTime awal, DateTime hariIni) {
  return showDatePicker(
    context: context,
    initialDate: awal,
    firstDate: DateTime(hariIni.year - 5),
    lastDate: DateTime(hariIni.year + 1, 12, 31),
    helpText: 'Pilih tanggal',
    cancelText: 'Batal',
    confirmText: 'Pilih',
  );
}

/// Umpan balik sesudah mencatat: peringatan anggaran, atau konfirmasi singkat.
void tampilkanHasilCatat(BuildContext context, AddOutcome hasil, AppState state) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  if (hasil.alerts.isNotEmpty) {
    final a = hasil.alerts.last;
    final persen = a.limit <= 0 ? 0 : (a.spent * 100 ~/ a.limit);
    final pesan = a.level == BudgetLevel.over
        ? 'Anggaran ${a.category.name} terlewati: ${formatRupiah(a.spent)} dari ${formatRupiah(a.limit)}'
        : 'Anggaran ${a.category.name} hampir habis ($persen%)';
    final scheme = Theme.of(context).colorScheme;
    messenger.showSnackBar(SnackBar(
      content: Text(pesan),
      backgroundColor: a.level == BudgetLevel.over ? scheme.expense : scheme.warning,
      duration: const Duration(seconds: 5),
    ));
    return;
  }
  messenger.showSnackBar(SnackBar(
    content: const Text('Tersimpan'),
    duration: const Duration(seconds: 4),
    action: SnackBarAction(
      label: 'Batalkan',
      onPressed: () => state.deleteTx(hasil.tx.id),
    ),
  ));
}
