// Titik masuk demo untuk memeriksa tampilan di peramban. Memakai data contoh di
// memori, tidak menyentuh basis data. Bukan bagian dari APK.
//
//   flutter build web -t tool/demo_main.dart --no-web-resources-cdn
import 'package:material_ui/material_ui.dart';
import 'package:minta/app.dart';
import 'package:minta/core/models.dart';
import 'package:minta/data/in_memory_repo.dart';
import 'package:minta/platform/file_io.dart';
import 'package:minta/state/app_state.dart';

class _TanpaBerkas implements FileIo {
  @override
  Future<String?> pickText() async => null;
  @override
  Future<void> shareText({required String fileName, required String content, required String mimeType, String? subject}) async {}
}

Future<void> main() async {
  final repo = InMemoryRepo();
  final s = await repo.load();
  await repo.updateWallet(s.wallets[0].copyWith(initialBalance: 450000));
  await repo.updateWallet(s.wallets[1].copyWith(initialBalance: 2300000));
  await repo.updateWallet(s.wallets[2].copyWith(initialBalance: 120000));
  await repo.saveSettings(s.settings.copyWith(paydayDay: 25, fixedBills: 900000, savings: 300000));
  final now = DateTime.now();
  DateTime hari(int mundur) => DateTime(now.year, now.month, now.day - mundur);
  MoneyTx k(int a, String n, int cat, int w, int d) =>
      MoneyTx(id: 0, type: TxType.expense, amount: a, walletId: w, categoryId: cat, date: hari(d), note: n);
  for (final t in [
    k(18000, 'Kopi', 1, 3, 0),
    k(32000, 'Makan siang', 1, 1, 0),
    k(50000, 'Bensin', 2, 1, 1),
    k(125000, 'Belanja bulanan', 3, 2, 2),
    k(54000, 'Netflix', 5, 2, 3),
    k(27500, 'Ojol', 2, 3, 3),
    k(210000, 'Listrik', 4, 2, 5),
    k(45000, 'Obat', 6, 1, 6),
    k(38000, 'Makan malam', 1, 1, 7),
    k(80000, 'Buku', 7, 2, 9),
    k(24000, 'Kopi', 1, 3, 12),
    k(300000, 'Belanja bulan lalu', 3, 2, 35),
    k(220000, 'Makan bulan lalu', 1, 1, 38),
  ]) {
    await repo.addTx(t);
  }
  await repo.addTx(MoneyTx(id: 0, type: TxType.income, amount: 4500000, walletId: 2, categoryId: 11, date: hari(8), note: 'Gaji'));
  await repo.addTx(MoneyTx(id: 0, type: TxType.income, amount: 4500000, walletId: 2, categoryId: 11, date: hari(38), note: 'Gaji'));
  await repo.setBudget(const Budget(categoryId: 1, monthlyLimit: 400000));
  await repo.setBudget(const Budget(categoryId: 3, monthlyLimit: 200000));
  await repo.setBudget(const Budget(categoryId: 5, monthlyLimit: 100000));
  final state = AppState(repo);
  await state.init();
  runApp(MintaApp(state: state, fileIo: _TanpaBerkas()));
}
