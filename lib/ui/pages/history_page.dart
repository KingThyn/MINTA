import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../common.dart';
import 'tx_form_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _cari = TextEditingController();
  String _query = '';
  TxType? _jenis;

  /// Id yang baru digeser: harus langsung hilang dari pohon widget sebelum
  /// penyimpanan selesai, kalau tidak Dismissible protes.
  final _disembunyikan = <int>{};

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  bool _cocok(MoneyTx t, AppState state) {
    if (_jenis != null && t.type != _jenis) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final kolom = [
      t.note,
      state.categoryById(t.categoryId)?.name ?? '',
      state.walletById(t.walletId)?.name ?? '',
      state.walletById(t.toWalletId)?.name ?? '',
      t.amount.toString(),
    ];
    return kolom.any((k) => k.toLowerCase().contains(q));
  }

  Future<void> _hapus(MoneyTx t, AppState state) async {
    setState(() => _disembunyikan.add(t.id));
    final dihapus = await state.deleteTx(t.id);
    if (!mounted) return;
    setState(() => _disembunyikan.remove(t.id));
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('Catatan dihapus'),
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'Batalkan',
        onPressed: () {
          if (dihapus != null) state.restoreTx(dihapus);
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final tampil = [
      for (final t in state.txs)
        if (!_disembunyikan.contains(t.id) && _cocok(t, state)) t
    ];

    final anak = <Widget>[];
    DateTime? hariIni;
    for (final t in tampil) {
      if (hariIni == null || !isSameDay(hariIni, t.date)) {
        hariIni = t.date;
        anak.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
          child: Text(
            labelHari(t.date, state.today),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.primary),
          ),
        ));
      }
      anak.add(Dismissible(
        key: ValueKey('tx-${t.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          color: scheme.errorContainer,
          child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
        ),
        onDismissed: (_) => _hapus(t, state),
        child: TxTile(
          tx: t,
          state: state,
          onTap: () async {
            final hasil = await Navigator.push<Object?>(
              context,
              MaterialPageRoute(builder: (_) => TxFormPage(editing: t)),
            );
            if (hasil is AddOutcome && context.mounted) tampilkanHasilCatat(context, hasil, state);
          },
        ),
      ));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TextField(
            key: const Key('cari'),
            controller: _cari,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari catatan, kategori, atau dompet',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _cari.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _jenis == null,
                onSelected: (_) => setState(() => _jenis = null),
              ),
              for (final j in TxType.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(namaJenis(j)),
                  selected: _jenis == j,
                  onSelected: (_) => setState(() => _jenis = j),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: tampil.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      state.txs.isEmpty
                          ? 'Belum ada catatan.\nKetuk Catat untuk memulai.'
                          : 'Tidak ada catatan yang cocok.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: anak),
        ),
      ],
    );
  }
}
