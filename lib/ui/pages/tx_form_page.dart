import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../common.dart';

/// Formulir lengkap. [editing] mengubah catatan yang ada; [draft] mengisi
/// formulir dari hasil bacaan kalimat cepat; keduanya kosong = catatan baru.
class TxFormPage extends StatefulWidget {
  const TxFormPage({super.key, this.editing, this.draft});

  final MoneyTx? editing;
  final MoneyTx? draft;

  @override
  State<TxFormPage> createState() => _TxFormPageState();
}

class _TxFormPageState extends State<TxFormPage> {
  late TxType _tipe;
  late int _dompet;
  int? _tujuan;
  int? _kategori;
  late DateTime _tanggal;
  late final TextEditingController _nominal;
  late final TextEditingController _catatan;
  String? _galatNominal;
  String? _galat;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final t = widget.editing ?? widget.draft;
    _tipe = t?.type ?? TxType.expense;
    _dompet = t?.walletId ?? state.defaultWalletId;
    _tujuan = t?.toWalletId;
    _kategori = t?.categoryId;
    _tanggal = t?.date ?? state.today;
    _nominal = TextEditingController(text: t == null ? '' : angkaUntukField(t.amount));
    _catatan = TextEditingController(text: t?.note ?? '');
  }

  @override
  void dispose() {
    _nominal.dispose();
    _catatan.dispose();
    super.dispose();
  }

  bool get _mengubah => widget.editing != null;

  Future<void> _simpan() async {
    final state = context.read<AppState>();
    final jumlah = bacaNominal(_nominal.text);
    setState(() {
      _galatNominal = (jumlah == null || jumlah <= 0) ? 'Isi nominal' : null;
      _galat = null;
    });
    if (_galatNominal != null) return;
    if (_tipe == TxType.transfer) {
      if (_tujuan == null) return setState(() => _galat = 'Pilih dompet tujuan');
      if (_tujuan == _dompet) return setState(() => _galat = 'Dompet asal dan tujuan harus berbeda');
    } else if (_kategori == null) {
      return setState(() => _galat = 'Pilih kategori');
    }
    final tx = MoneyTx(
      id: widget.editing?.id ?? 0,
      type: _tipe,
      amount: jumlah!,
      walletId: _dompet,
      toWalletId: _tipe == TxType.transfer ? _tujuan : null,
      categoryId: _tipe == TxType.transfer ? null : _kategori,
      date: _tanggal,
      note: _catatan.text,
    );
    if (_mengubah) {
      await state.updateTx(tx);
      if (mounted) Navigator.pop(context, true);
    } else {
      final hasil = await state.addTx(tx);
      if (mounted) Navigator.pop(context, hasil);
    }
  }

  Future<void> _hapus() async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final dihapus = await state.deleteTx(widget.editing!.id);
    if (!mounted) return;
    Navigator.pop(context, true);
    if (dihapus != null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
        content: const Text('Catatan dihapus'),
        action: SnackBarAction(label: 'Batalkan', onPressed: () => state.restoreTx(dihapus)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final kategori = state.categoryById(_kategori);
    final tujuan = state.walletById(_tujuan);
    return Scaffold(
      appBar: AppBar(
        title: Text(_mengubah ? 'Ubah catatan' : 'Catatan baru'),
        actions: [
          if (_mengubah)
            IconButton(
              key: const Key('form-hapus'),
              tooltip: 'Hapus catatan',
              icon: const Icon(Icons.delete_outline),
              onPressed: _hapus,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          JenisPicker(
            nilai: _tipe,
            onChanged: (j) => setState(() {
              if (j != _tipe) _kategori = null;
              _tipe = j;
            }),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('form-nominal'),
            controller: _nominal,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            style: Theme.of(context).textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: 'Nominal',
              prefixText: 'Rp ',
              errorText: _galatNominal,
            ),
          ),
          const SizedBox(height: 12),
          if (_tipe != TxType.transfer)
            _Baris(
              key: const Key('form-kategori'),
              ikon: ikonKategori(kategori?.name),
              label: 'Kategori',
              nilai: kategori?.name ?? 'Pilih kategori',
              menonjol: kategori == null,
              onTap: () async {
                final id = await pilihKategori(context,
                    categories: state.categories, type: _tipe, selectedId: _kategori);
                if (id != null) setState(() => _kategori = id);
              },
            ),
          _Baris(
            key: const Key('form-dompet'),
            ikon: Icons.account_balance_wallet_outlined,
            label: _tipe == TxType.transfer ? 'Dari dompet' : 'Dompet',
            nilai: state.walletById(_dompet)?.name ?? '?',
            onTap: () async {
              final id = await pilihDompet(context, wallets: state.wallets, selectedId: _dompet);
              if (id != null) setState(() => _dompet = id);
            },
          ),
          if (_tipe == TxType.transfer)
            _Baris(
              key: const Key('form-dompet-tujuan'),
              ikon: Icons.south_east,
              label: 'Ke dompet',
              nilai: tujuan?.name ?? 'Pilih tujuan',
              menonjol: tujuan == null,
              onTap: () async {
                final id = await pilihDompet(context,
                    wallets: state.wallets, selectedId: _tujuan, excludeId: _dompet);
                if (id != null) setState(() => _tujuan = id);
              },
            ),
          _Baris(
            key: const Key('form-tanggal'),
            ikon: Icons.event,
            label: 'Tanggal',
            nilai: labelHari(_tanggal, state.today),
            onTap: () async {
              final d = await pilihTanggal(context, _tanggal, state.today);
              if (d != null) setState(() => _tanggal = dateOnly(d));
            },
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('form-catatan'),
            controller: _catatan,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
          if (_galat != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_galat!, style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 20),
          ElevatedButton(
            key: const Key('form-simpan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _simpan,
            child: Text(_mengubah ? 'Simpan perubahan' : 'Simpan'),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    super.key,
    required this.ikon,
    required this.label,
    required this.nilai,
    required this.onTap,
    this.menonjol = false,
  });

  final IconData ikon;
  final String label;
  final String nilai;
  final VoidCallback onTap;
  final bool menonjol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(ikon),
      title: Text(label, style: Theme.of(context).textTheme.bodySmall),
      subtitle: Text(
        nilai,
        style: TextStyle(
          fontSize: 16,
          color: menonjol ? scheme.error : scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
