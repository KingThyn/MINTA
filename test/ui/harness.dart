import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minta/app.dart';
import 'package:minta/core/models.dart';
import 'package:minta/data/in_memory_repo.dart';
import 'package:minta/platform/file_io.dart';
import 'package:minta/state/app_state.dart';

/// Hari tetap supaya hitungan jatah dan tanggal bisa dipastikan.
final sekarangTes = DateTime(2026, 12, 17, 10);

class FakeFileIo implements FileIo {
  final shared = <({String fileName, String content, String mimeType})>[];
  String? nextPick;

  @override
  Future<void> shareText({
    required String fileName,
    required String content,
    required String mimeType,
    String? subject,
  }) async {
    shared.add((fileName: fileName, content: content, mimeType: mimeType));
  }

  @override
  Future<String?> pickText() async => nextPick;
}

class Harness {
  Harness(this.state, this.repo, this.io);
  final AppState state;
  final InMemoryRepo repo;
  final FakeFileIo io;
}

/// Saldo Tunai Rp1.000.000, tagihan Rp200.000, tabungan Rp56.000, gajian tgl 25:
/// pada 17 Des tersisa 8 hari, jadi jatah = 744.000 / 8 = Rp93.000.
Future<void> seedSaldo(InMemoryRepo repo) async {
  final s = await repo.load();
  await repo.updateWallet(s.wallets.first.copyWith(initialBalance: 1000000));
  await repo.saveSettings(s.settings.copyWith(paydayDay: 25, fixedBills: 200000, savings: 56000));
}

MoneyTx keluar(int amount, String note, {int cat = 1, int wallet = 1, DateTime? date}) => MoneyTx(
    id: 0, type: TxType.expense, amount: amount, walletId: wallet, categoryId: cat,
    date: date ?? DateTime(2026, 12, 17), note: note);

MoneyTx masuk(int amount, String note, {int cat = 11, int wallet = 1, DateTime? date}) => MoneyTx(
    id: 0, type: TxType.income, amount: amount, walletId: wallet, categoryId: cat,
    date: date ?? DateTime(2026, 12, 17), note: note);

Future<Harness> pumpMinta(
  WidgetTester tester, {
  Future<void> Function(InMemoryRepo repo)? setup,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final repo = InMemoryRepo();
  await seedSaldo(repo);
  if (setup != null) await setup(repo);
  final state = AppState(repo, clock: () => sekarangTes);
  await state.init();
  final io = FakeFileIo();
  await tester.pumpWidget(MintaApp(state: state, fileIo: io));
  await tester.pumpAndSettle();
  return Harness(state, repo, io);
}

/// Pindah tab lewat bilah navigasi bawah.
Future<void> keTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

Future<void> ketik(WidgetTester tester, String key, String teks) async {
  await tester.enterText(find.byKey(Key(key)), teks);
  await tester.pump();
}

/// Menggulir hanya bila [f] belum terlihat; daftar panjang dibangun malas.
Future<void> gulirKe(WidgetTester tester, Finder f) async {
  if (f.hitTestable().evaluate().isNotEmpty) return;
  final daftar = find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(f, 300, scrollable: daftar);
}

Future<void> ketuk(WidgetTester tester, Finder f) async {
  await gulirKe(tester, f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> ketukKunci(WidgetTester tester, String key) => ketuk(tester, find.byKey(Key(key)));

Future<void> ketukTeks(WidgetTester tester, String teks) => ketuk(tester, find.text(teks));


/// Nominal jatah harian pada kartu di beranda.
void expectJatah(WidgetTester tester, String nominal) {
  expect(tester.widget<Text>(find.byKey(const Key('jatah-nominal'))).data, nominal);
}
