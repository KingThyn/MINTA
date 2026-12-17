import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/date_utils.dart';

void main() {
  group('daysInMonth', () {
    test('bulan biasa dan Februari', () {
      expect(daysInMonth(2026, 12), 31);
      expect(daysInMonth(2026, 4), 30);
      expect(daysInMonth(2026, 2), 28);
      expect(daysInMonth(2028, 2), 29);
    });
  });

  group('nextPayday', () {
    test('gajian masih di depan bulan ini', () {
      expect(nextPayday(DateTime(2026, 12, 20), 25), DateTime(2026, 12, 25));
    });

    test('hari ini tepat tanggal gajian: gajian berikutnya bulan depan', () {
      expect(nextPayday(DateTime(2026, 12, 25), 25), DateTime(2027, 1, 25));
    });

    test('lewat tanggal gajian: bulan depan, ganti tahun bila perlu', () {
      expect(nextPayday(DateTime(2026, 12, 26), 25), DateTime(2027, 1, 25));
    });

    test('tanggal 31 dipangkas ke akhir bulan yang lebih pendek', () {
      expect(nextPayday(DateTime(2026, 2, 10), 31), DateTime(2026, 2, 28));
      expect(nextPayday(DateTime(2026, 2, 28), 31), DateTime(2026, 3, 31));
    });
  });

  group('daysUntilPayday', () {
    test('mengabaikan jam dan menghitung hari ini', () {
      expect(daysUntilPayday(DateTime(2026, 12, 20, 15, 30), 25), 5);
    });

    test('pada hari gajian hitung sampai gajian bulan depan', () {
      expect(daysUntilPayday(DateTime(2026, 12, 25), 25), 31);
    });
  });

  group('format tanggal Indonesia', () {
    test('format pendek', () {
      expect(formatTanggal(DateTime(2026, 12, 17)), '17 Des 2026');
    });

    test('format panjang dengan nama hari', () {
      expect(formatTanggalPanjang(DateTime(2026, 12, 17)), 'Kamis, 17 Des 2026');
    });

    test('nama bulan', () {
      expect(namaBulan(12), 'Desember');
      expect(namaBulanPendek(1), 'Jan');
    });
  });

  group('utilitas bulan', () {
    test('dateOnly membuang jam', () {
      expect(dateOnly(DateTime(2026, 12, 17, 23, 59)), DateTime(2026, 12, 17));
    });

    test('isSameMonth', () {
      expect(isSameMonth(DateTime(2026, 12, 1), DateTime(2026, 12, 31)), isTrue);
      expect(isSameMonth(DateTime(2026, 12, 1), DateTime(2027, 12, 1)), isFalse);
    });

    test('addMonths melewati batas tahun', () {
      expect(addMonths(DateTime(2026, 11, 1), 3), DateTime(2027, 2, 1));
      expect(addMonths(DateTime(2026, 1, 1), -2), DateTime(2025, 11, 1));
    });
  });

  group('isSameDay', () {
    test('hari yang sama walau jamnya berbeda', () {
      expect(isSameDay(DateTime(2026, 12, 17, 0, 5), DateTime(2026, 12, 17, 23, 59)), isTrue);
    });
    test('hari berbeda, bulan berbeda, tahun berbeda', () {
      expect(isSameDay(DateTime(2026, 12, 17), DateTime(2026, 12, 18)), isFalse);
      expect(isSameDay(DateTime(2026, 12, 17), DateTime(2026, 11, 17)), isFalse);
      expect(isSameDay(DateTime(2026, 12, 17), DateTime(2025, 12, 17)), isFalse);
    });
  });
}
