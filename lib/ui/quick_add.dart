import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/date_utils.dart';
import '../core/models.dart';
import '../core/quick_parser.dart';
import '../core/rupiah.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'pages/tx_form_page.dart';

/// Membuka lembar "Catat": ketik satu kalimat, cek, simpan.
Future<void> bukaCatatCepat(BuildContext context) async {
  final state = context.read<AppState>();
  final hasil = await showModalBottomSheet<Object?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const QuickAddSheet(),
    ),
  );
  if (!context.mounted) return;
  if (hasil is AddOutcome) {
    tampilkanHasilCatat(context, hasil, state);
  } else if (hasil is MoneyTx) {
    final dariForm = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => TxFormPage(draft: hasil)),
    );
    if (dariForm is AddOutcome && context.mounted) tampilkanHasilCatat(context, dariForm, state);
  }
}

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({super.key});

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _input = TextEditingController();
  ParsedEntry? _p;

  // Pilihan pengguna yang menimpa hasil bacaan.
  TxType? _jenis;
  int? _kategori;
  int? _dompet;
  int? _dompetTujuan;
  DateTime? _tanggal;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String teks) {
    final state = context.read<AppState>();
    setState(() {
      if (teks.trim().isEmpty) {
        _p = null;
        _jenis = _kategori = _dompet = _dompetTujuan = null;
        _tanggal = null;
      } else {
        _p = state.parse(teks);
      }
    });
  }

  TxType get _tipe => _jenis ?? _p!.type;

  int? get _idKategori {
    final p = _p!;
    if (_tipe == TxType.transfer) return null;
    if (_kategori != null) return _kategori;
    return _tipe == p.type ? p.categoryId : null;
  }

  int get _idDompet => _dompet ?? _p!.walletId;

  int? get _idTujuan {
    if (_tipe != TxType.transfer) return null;
    return _dompetTujuan ?? (_p!.type == TxType.transfer ? _p!.toWalletId : null);
  }

  DateTime get _tgl => _tanggal ?? _p!.date;

  bool get _bisaSimpan {
    final p = _p;
    if (p == null || p.amount == null || p.amount! <= 0) return false;
    if (_tipe == TxType.transfer) return _idTujuan != null && _idTujuan != _idDompet;
    return _idKategori != null;
  }

  MoneyTx _draft() => MoneyTx(
        id: 0,
        type: _tipe,
        amount: _p?.amount ?? 0,
        walletId: _idDompet,
        toWalletId: _idTujuan,
        categoryId: _idKategori,
        date: _tgl,
        note: _p?.note ?? '',
      );

  Future<void> _simpan() async {
    final state = context.read<AppState>();
    final p = _p!;
    final hasil = await state.addTx(_draft());
    // Koreksi kategori dipelajari supaya kalimat serupa langsung benar berikutnya.
    final id = _idKategori;
    if (_tipe != TxType.transfer && id != null && id != p.categoryId && p.note.isNotEmpty) {
      await state.learnFrom(p.note, id);
    }
    if (mounted) Navigator.pop(context, hasil);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bawah = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bawah),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('quick-input'),
              controller: _input,
              autofocus: true,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onChanged: _onChanged,
              onSubmitted: (_) {
                if (_bisaSimpan) _simpan();
              },
              decoration: const InputDecoration(
                labelText: 'Catat apa?',
                hintText: 'mis. kopi 18rb gopay',
                prefixIcon: Icon(Icons.bolt),
              ),
            ),
            const SizedBox(height: 12),
            if (_p == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Contoh: "makan siang 25rb", "gajian 5jt bca", "topup gopay 50rb", "bensin 30rb kemarin".',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              _preview(context, state),
          ],
        ),
      ),
    );
  }

  Widget _preview(BuildContext context, AppState state) {
    final p = _p!;
    final scheme = Theme.of(context).colorScheme;
    final tipe = _tipe;
    final dompet = state.walletById(_idDompet);
    final tujuan = state.walletById(_idTujuan);
    final kategori = state.categoryById(_idKategori);
    return Card(
      key: const Key('preview'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JenisPicker(
              nilai: tipe,
              onChanged: (j) => setState(() {
                if (j != _jenis) _kategori = null;
                _jenis = j;
              }),
            ),
            const SizedBox(height: 12),
            if (p.amount == null)
              Text('Nominal belum terbaca', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600))
            else
              Text(
                formatRupiah(p.amount!),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            if (p.flags.contains(ParseFlag.multipleAmounts))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Ada lebih dari satu angka; yang dipakai angka pertama. Salah? Pakai Form lengkap.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (tipe == TxType.transfer)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${dompet?.name ?? '?'} → ${tujuan?.name ?? 'pilih tujuan'}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (tipe != TxType.transfer)
                  ActionChip(
                    key: const Key('chip-kategori'),
                    avatar: Icon(kategori == null ? Icons.help_outline : ikonKategori(kategori.name), size: 18),
                    label: Text(kategori?.name ?? 'Pilih kategori'),
                    backgroundColor: kategori == null ? scheme.errorContainer : null,
                    onPressed: () async {
                      final id = await pilihKategori(context,
                          categories: state.categories, type: tipe, selectedId: _idKategori);
                      if (id != null) setState(() => _kategori = id);
                    },
                  ),
                ActionChip(
                  key: const Key('chip-dompet'),
                  avatar: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                  label: Text(tipe == TxType.transfer ? 'Dari ${dompet?.name ?? '?'}' : (dompet?.name ?? '?')),
                  onPressed: () async {
                    final id = await pilihDompet(context, wallets: state.wallets, selectedId: _idDompet);
                    if (id != null) setState(() => _dompet = id);
                  },
                ),
                if (tipe == TxType.transfer)
                  ActionChip(
                    key: const Key('chip-dompet-tujuan'),
                    avatar: const Icon(Icons.south_east, size: 18),
                    label: Text('Ke ${tujuan?.name ?? 'pilih tujuan'}'),
                    backgroundColor: tujuan == null ? scheme.errorContainer : null,
                    onPressed: () async {
                      final id = await pilihDompet(context,
                          wallets: state.wallets, selectedId: _idTujuan, excludeId: _idDompet);
                      if (id != null) setState(() => _dompetTujuan = id);
                    },
                  ),
                ActionChip(
                  key: const Key('chip-tanggal'),
                  avatar: const Icon(Icons.event, size: 18),
                  label: Text(labelHari(_tgl, state.today)),
                  onPressed: () async {
                    final d = await pilihTanggal(context, _tgl, state.today);
                    if (d != null) setState(() => _tanggal = dateOnly(d));
                  },
                ),
              ],
            ),
            if (p.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Catatan: ${p.note}', style: Theme.of(context).textTheme.bodyMedium),
              ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, _draft()),
                  child: const Text('Form lengkap'),
                ),
                ElevatedButton(
                  key: const Key('btn-simpan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                  ),
                  onPressed: _bisaSimpan ? _simpan : null,
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
