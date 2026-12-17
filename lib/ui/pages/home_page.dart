import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/rupiah.dart';
import '../../state/app_state.dart';
import '../common.dart';
import '../theme.dart';
import 'tx_form_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onSeeAll});
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final terbaru = state.txs.take(5).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        _KartuJatah(state: state),
        const SizedBox(height: 16),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: state.wallets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final w = state.wallets[i];
              final saldo = state.balanceOf(w);
              final scheme = Theme.of(context).colorScheme;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.name, style: Theme.of(context).textTheme.labelMedium),
                    Text(
                      formatRupiah(saldo),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: saldo < 0 ? scheme.expense : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text('Terbaru', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            if (state.txs.length > terbaru.length)
              TextButton(onPressed: onSeeAll, child: const Text('Lihat semua')),
          ],
        ),
        if (terbaru.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(Icons.edit_note, size: 48, color: Theme.of(context).colorScheme.outline),
                const SizedBox(height: 8),
                const Text(
                  'Belum ada catatan.\nKetuk Catat lalu ketik, misalnya "kopi 18rb gopay".',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          for (final t in terbaru)
            TxTile(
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
      ],
    );
  }
}

class _KartuJatah extends StatelessWidget {
  const _KartuJatah({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final a = state.allowance;
    final scheme = Theme.of(context).colorScheme;
    final putih = scheme.onPrimary;
    final sisaSetelahTagihan = a.spendable;
    return Container(
      key: const Key('kartu-jatah'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, Color.lerp(scheme.primary, Colors.black, 0.25)!],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Jatah aman hari ini', style: TextStyle(color: putih.withValues(alpha: 0.85))),
          const SizedBox(height: 4),
          Text(
            formatRupiah(a.perDay),
            key: const Key('jatah-nominal'),
            style: TextStyle(color: putih, fontSize: 40, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${a.daysLeft} hari lagi sampai gajian',
            style: TextStyle(color: putih.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: 14),
          if (a.overspent)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: putih, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Saldo belum cukup untuk tagihan dan tabungan (kurang ${formatRupiah(-sisaSetelahTagihan)}).',
                      style: TextStyle(color: putih),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Total saldo ${formatRupiah(state.totalBalance)} · bisa dipakai ${formatRupiah(sisaSetelahTagihan)}',
              style: TextStyle(color: putih.withValues(alpha: 0.85), fontSize: 12.5),
            ),
        ],
      ),
    );
  }
}
