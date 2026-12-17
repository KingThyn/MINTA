import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/models.dart';
import 'package:minta/core/quick_parser.dart';

import 'parser_fixtures.dart';

int? amountOf(String s) => parseQuickEntry(s, makeCtx()).amount;

void main() {
  group('nominal', () {
    final kasus = <String, int>{
      'kopi 25rb': 25000,
      'kopi 25 rb': 25000,
      'kopi 25ribu': 25000,
      'kopi 25 ribu': 25000,
      'kopi 25k': 25000,
      'kopi 25K': 25000,
      'makan 2,5jt': 2500000,
      'makan 2.5jt': 2500000,
      'makan 1 juta': 1000000,
      'makan 1jt': 1000000,
      'makan 1,5 juta': 1500000,
      'kopi Rp25.000': 25000,
      'kopi Rp 25.000,-': 25000,
      'kopi rp25000': 25000,
      'kopi 18.500': 18500,
      'kopi 25000': 25000,
      'gaji 12.000.000': 12000000,
      'sejuta buat jajan': 1000000,
      'setengah juta buat jajan': 500000,
    };
    kasus.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(amountOf(input), expected);
      });
    });

    test('tanpa angka: nominal null dan entri belum lengkap', () {
      final r = parseQuickEntry('beli kopi', makeCtx());
      expect(r.amount, isNull);
      expect(r.isComplete, isFalse);
    });

    test('jumlah barang kecil tanpa satuan diabaikan', () {
      expect(amountOf('beli 2 kopi 36rb'), 36000);
      expect(amountOf('beras 5kg 70rb'), 70000);
    });

    test('angka setelah "tanggal" adalah tanggal, bukan nominal', () {
      expect(amountOf('bayar listrik 150rb tanggal 5'), 150000);
      expect(amountOf('bayar listrik tanggal 5 150rb'), 150000);
    });

    test('huruf k pada kata lain bukan satuan ribu', () {
      expect(amountOf('beli 2 kopi 36rb'), isNot(2000));
      expect(amountOf('kopi 2kg 40rb'), 40000);
    });

    test('lebih dari satu nominal: ambil yang pertama dan beri tanda', () {
      final r = parseQuickEntry('ayam 25rb nasi 5rb', makeCtx());
      expect(r.amount, 25000);
      expect(r.flags, contains(ParseFlag.multipleAmounts));
    });
  });

  group('tanggal', () {
    // "sekarang" pada makeCtx: Kamis 17 Des 2026
    DateTime dateOf(String s) => parseQuickEntry(s, makeCtx()).date;

    test('tanpa kata waktu: hari ini', () {
      expect(dateOf('kopi 18rb'), DateTime(2026, 12, 17));
    });

    test('hari ini, tadi pagi, barusan: hari ini', () {
      expect(dateOf('kopi 18rb hari ini'), DateTime(2026, 12, 17));
      expect(dateOf('kopi 18rb tadi pagi'), DateTime(2026, 12, 17));
      expect(dateOf('kopi 18rb barusan'), DateTime(2026, 12, 17));
    });

    test('kemarin dan kemarin lusa', () {
      expect(dateOf('kopi 18rb kemarin'), DateTime(2026, 12, 16));
      expect(dateOf('kopi 18rb kemarin lusa'), DateTime(2026, 12, 15));
    });

    test('N hari lalu', () {
      expect(dateOf('kopi 18rb 3 hari lalu'), DateTime(2026, 12, 14));
      expect(dateOf('kopi 18rb 2 hari yang lalu'), DateTime(2026, 12, 15));
    });

    test('tanggal N di bulan ini bila belum lewat jauh', () {
      expect(dateOf('listrik 150rb tanggal 5'), DateTime(2026, 12, 5));
      expect(dateOf('listrik 150rb tgl 17'), DateTime(2026, 12, 17));
    });

    test('tanggal N yang masih di depan dianggap bulan lalu', () {
      expect(dateOf('listrik 150rb tgl 20'), DateTime(2026, 11, 20));
    });

    test('tanggal tidak valid diabaikan', () {
      expect(dateOf('listrik 150rb tanggal 45'), DateTime(2026, 12, 17));
    });

    test('jam diabaikan: selalu tanggal saja', () {
      final r = parseQuickEntry('kopi 18rb',
          makeCtx(now: DateTime(2026, 12, 17, 23, 59)));
      expect(r.date, DateTime(2026, 12, 17));
    });
  });

  group('jenis transaksi', () {
    TxType typeOf(String s) => parseQuickEntry(s, makeCtx()).type;

    test('default pengeluaran', () {
      expect(typeOf('kopi 18rb'), TxType.expense);
    });

    test('kata pemasukan', () {
      expect(typeOf('gaji 5jt'), TxType.income);
      expect(typeOf('dikasih ibu 200rb'), TxType.income);
      expect(typeOf('terima bonus 1jt'), TxType.income);
    });

    test('kata kerja bayar atau beli membatalkan kesan pemasukan', () {
      expect(typeOf('bayar gaji karyawan 3jt'), TxType.expense);
      expect(typeOf('beli hadiah 100rb'), TxType.expense);
    });
  });

  group('dompet dan transfer', () {
    test('dompet disebut di kalimat', () {
      final r = parseQuickEntry('kopi 18rb gopay', makeCtx());
      expect(r.walletId, 3);
    });

    test('tanpa dompet: memakai dompet default', () {
      expect(parseQuickEntry('kopi 18rb', makeCtx()).walletId, 1);
      expect(parseQuickEntry('kopi 18rb', makeCtx(defaultWalletId: 2)).walletId, 2);
    });

    test('dari X ke Y menjadi transfer', () {
      final r = parseQuickEntry('transfer dari bca ke gopay 100rb', makeCtx());
      expect(r.type, TxType.transfer);
      expect(r.walletId, 2);
      expect(r.toWalletId, 3);
      expect(r.amount, 100000);
      expect(r.categoryId, isNull);
      expect(r.needsAi, isFalse);
    });

    test('topup dompet tunggal: tujuan = dompet itu, asal = dompet default', () {
      final r = parseQuickEntry('topup gopay 100rb', makeCtx());
      expect(r.type, TxType.transfer);
      expect(r.toWalletId, 3);
      expect(r.walletId, 1);
    });

    test('asal tidak boleh sama dengan tujuan', () {
      final r = parseQuickEntry('topup gopay 100rb', makeCtx(defaultWalletId: 3));
      expect(r.type, TxType.transfer);
      expect(r.toWalletId, 3);
      expect(r.walletId, isNot(3));
    });

    test('transfer ke orang (tanpa dompet kedua) adalah pengeluaran', () {
      final r = parseQuickEntry('transfer ke ibu 500rb', makeCtx());
      expect(r.type, TxType.expense);
      expect(r.amount, 500000);
    });
  });

  group('kategori', () {
    int? catOf(String s, {Map<String, int> learned = const {}}) =>
        parseQuickEntry(s, makeCtx(learned: learned)).categoryId;

    test('kata kunci bawaan', () {
      expect(catOf('kopi 18rb'), 1);
      expect(catOf('bensin 50rb'), 2);
      expect(catOf('gaji 5jt'), 11);
    });

    test('kata kunci lebih panjang menang saat seri', () {
      // "cicilan" (Tagihan) lebih spesifik daripada "hp" (Belanja)
      expect(catOf('cicilan hp 750rb'), 4);
    });

    test('kategori tidak dikenal: null dan perlu AI', () {
      final r = parseQuickEntry('starbucks 55rb', makeCtx());
      expect(r.categoryId, isNull);
      expect(r.needsAi, isTrue);
    });

    test('aturan hasil belajar dipakai untuk kata yang belum dikenal', () {
      expect(catOf('starbucks 55rb', learned: {'starbucks': 1}), 1);
    });

    test('aturan hasil belajar menang atas kata kunci bawaan', () {
      expect(catOf('kopi 18rb', learned: {'kopi': 3}), 3);
    });

    test('aturan belajar untuk kategori jenis lain diabaikan', () {
      // 11 = kategori pemasukan, tidak boleh dipakai untuk pengeluaran
      expect(catOf('starbucks 55rb', learned: {'starbucks': 11}), isNull);
    });
  });

  group('catatan', () {
    String noteOf(String s) => parseQuickEntry(s, makeCtx()).note;

    test('membuang nominal dan dompet', () {
      expect(noteOf('kopi 18rb gopay'), 'Kopi');
    });

    test('membuang kata waktu', () {
      expect(noteOf('makan siang 25rb kemarin'), 'Makan siang');
    });

    test('membuang kata sambung dompet (pakai, via)', () {
      expect(noteOf('Beli kopi susu 22.000 pakai gopay'), 'Beli kopi susu');
    });

    test('kapital di awal, sisanya apa adanya', () {
      expect(noteOf('gaji 5jt'), 'Gaji');
    });

    test('hanya angka: catatan kosong', () {
      expect(noteOf('25rb'), '');
    });
  });

  group('learnKeyword', () {
    test('kata pertama catatan, huruf kecil', () {
      expect(learnKeyword('Indomaret'), 'indomaret');
      expect(learnKeyword('Kopi Kenangan'), 'kopi');
    });

    test('terlalu pendek atau kosong: tidak dipelajari', () {
      expect(learnKeyword(''), isNull);
      expect(learnKeyword('di'), isNull);
    });

    test('melewati kata depan umum', () {
      expect(learnKeyword('beli starbucks'), 'starbucks');
    });
  });
}
