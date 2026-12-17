import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/defaults.dart';
import 'package:minta/core/models.dart';
import 'package:minta/core/quick_parser.dart';

import 'parser_corpus.dart';
import 'parser_fixtures.dart';

String _jenis(TxType t) => switch (t) {
      TxType.expense => 'pengeluaran',
      TxType.income => 'pemasukan',
      TxType.transfer => 'transfer',
    };

void main() {
  test('korpus berisi tepat 200 kalimat', () {
    expect(kCorpus.length, 200);
  });

  test('parser lokal membaca minimal 90% korpus dengan benar tanpa koreksi', () {
    final wallets = {for (final w in defaultWallets()) w.id: w.name};
    final cats = {for (final c in defaultCategories()) c.id: c.name};
    final ctx = makeCtx();

    final salah = <String>[];
    for (final k in kCorpus) {
      final r = parseQuickEntry(k.input, ctx);
      final ok = r.amount == k.amount &&
          _jenis(r.type) == k.jenis &&
          wallets[r.walletId] == k.dompet &&
          (k.jenis == 'transfer'
              ? wallets[r.toWalletId] == k.ke
              : cats[r.categoryId] == k.kategori);
      if (!ok) {
        salah.add('"${k.input}" -> jumlah=${r.amount} jenis=${_jenis(r.type)} '
            'dompet=${wallets[r.walletId]} ke=${wallets[r.toWalletId]} '
            'kategori=${cats[r.categoryId]} | diharapkan: ${k.amount} ${k.jenis} '
            '${k.dompet} ${k.ke ?? ''} ${k.kategori}');
      }
    }

    final benar = kCorpus.length - salah.length;
    final akurasi = benar / kCorpus.length;
    // ignore: avoid_print
    print('Akurasi parser: $benar/${kCorpus.length} = '
        '${(akurasi * 100).toStringAsFixed(1)}%');
    for (final s in salah) {
      // ignore: avoid_print
      print('  SALAH: $s');
    }
    expect(akurasi, greaterThanOrEqualTo(0.90));
  });
}
