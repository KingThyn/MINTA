import 'models.dart';

/// Saldo satu dompet = saldo awal + pemasukan - pengeluaran - transfer keluar
/// + transfer masuk.
int walletBalance(Wallet wallet, List<MoneyTx> txs) {
  var saldo = wallet.initialBalance;
  for (final t in txs) {
    switch (t.type) {
      case TxType.income:
        if (t.walletId == wallet.id) saldo += t.amount;
      case TxType.expense:
        if (t.walletId == wallet.id) saldo -= t.amount;
      case TxType.transfer:
        if (t.walletId == wallet.id) saldo -= t.amount;
        if (t.toWalletId == wallet.id) saldo += t.amount;
    }
  }
  return saldo;
}

/// Jumlah saldo dompet yang ikut dihitung dalam jatah harian.
int allowanceBalance(List<Wallet> wallets, List<MoneyTx> txs) {
  var total = 0;
  for (final w in wallets) {
    if (w.countsInAllowance) total += walletBalance(w, txs);
  }
  return total;
}
