import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/balance.dart';
import 'package:minta/core/models.dart';

MoneyTx tx(int id, TxType type, int amount, int walletId,
        {int? to, int? cat, DateTime? date}) =>
    MoneyTx(
      id: id,
      type: type,
      amount: amount,
      walletId: walletId,
      toWalletId: to,
      categoryId: cat,
      date: date ?? DateTime(2026, 12, 1),
    );

void main() {
  const tunai = Wallet(id: 1, name: 'Tunai', initialBalance: 100000);
  const bank = Wallet(id: 2, name: 'Bank');

  test('saldo awal tanpa transaksi', () {
    expect(walletBalance(tunai, const []), 100000);
  });

  test('pemasukan menambah, pengeluaran mengurangi', () {
    final txs = [
      tx(1, TxType.income, 50000, 1),
      tx(2, TxType.expense, 20000, 1),
    ];
    expect(walletBalance(tunai, txs), 130000);
  });

  test('transfer keluar mengurangi dompet asal, masuk menambah dompet tujuan', () {
    final txs = [tx(1, TxType.transfer, 10000, 1, to: 2)];
    expect(walletBalance(tunai, txs), 90000);
    expect(walletBalance(bank, txs), 10000);
  });

  test('transaksi dompet lain tidak memengaruhi saldo', () {
    final txs = [tx(1, TxType.expense, 99999, 2)];
    expect(walletBalance(tunai, txs), 100000);
  });

  test('totalBalance hanya menjumlah dompet yang ikut jatah harian', () {
    const simpanan = Wallet(
        id: 3, name: 'Simpanan', initialBalance: 5000000, countsInAllowance: false);
    final txs = [tx(1, TxType.expense, 20000, 1)];
    expect(allowanceBalance([tunai, bank, simpanan], txs), 80000);
  });
}
