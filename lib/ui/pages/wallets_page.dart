import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models.dart';
import '../../core/rupiah.dart';
import '../../state/app_state.dart';
import '../dialogs.dart';
import '../theme.dart';

class WalletsPage extends StatelessWidget {
  const WalletsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet'),
        actions: [
          TextButton.icon(
            onPressed: () => _transfer(context, state),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Transfer'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formDompet(context, state, null),
        icon: const Icon(Icons.add),
        label: const Text('Tambah dompet'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Ketuk dompet untuk mengubah saldo atau namanya. Dompet bertanda "tidak ikut jatah" tidak dihitung dalam jatah harian, cocok untuk tabungan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          for (final w in state.wallets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  onTap: () => _formDompet(context, state, w),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: const Icon(Icons.account_balance_wallet_outlined),
                  ),
                  title: Text(w.name),
                  subtitle: w.countsInAllowance ? null : const Text('Tidak ikut jatah harian'),
                  trailing: Text(
                    formatRupiah(state.balanceOf(w)),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: state.balanceOf(w) < 0 ? scheme.expense : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _formDompet(BuildContext context, AppState state, Wallet? w) async {
    final saldoSekarang = w == null ? 0 : state.balanceOf(w);
    final e = await showDialog<WalletEdit>(
      context: context,
      builder: (_) => WalletDialog(wallet: w, saldoSekarang: saldoSekarang),
    );
    if (e == null) return;

    if (e.aksi == WalletAction.hapus && w != null) {
      final berhasil = await state.deleteWallet(w.id);
      if (!berhasil && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Dompet ini masih punya catatan, jadi tidak bisa dihapus.'),
        ));
      }
      return;
    }
    if (w == null) {
      await state.addWallet(Wallet(
        id: 0, name: e.nama, initialBalance: e.saldo, aliases: e.alias, countsInAllowance: e.ikutJatah));
    } else {
      // Saldo yang diketik = saldo sebenarnya; selisihnya masuk ke saldo awal.
      final awalBaru = e.saldoDiubah ? e.saldo - (saldoSekarang - w.initialBalance) : w.initialBalance;
      await state.updateWallet(w.copyWith(
        name: e.nama, initialBalance: awalBaru, aliases: e.alias, countsInAllowance: e.ikutJatah));
    }
  }

  Future<void> _transfer(BuildContext context, AppState state) async {
    if (state.wallets.length < 2) return;
    final t = await showDialog<TransferInput>(
      context: context,
      builder: (_) => TransferDialog(wallets: state.wallets),
    );
    if (t == null) return;
    await state.addTx(MoneyTx(
      id: 0, type: TxType.transfer, amount: t.nominal, walletId: t.dari, toWalletId: t.ke, date: state.today));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transfer tercatat')));
    }
  }
}
