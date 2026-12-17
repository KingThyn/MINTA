import 'package:flutter_test/flutter_test.dart';
import 'package:minta/core/rupiah.dart';

void main() {
  group('formatRupiah', () {
    test('nol ditulis Rp 0', () {
      expect(formatRupiah(0), 'Rp 0');
    });

    test('angka di bawah seribu tanpa pemisah', () {
      expect(formatRupiah(999), 'Rp 999');
    });

    test('pemisah ribuan memakai titik', () {
      expect(formatRupiah(18500), 'Rp 18.500');
      expect(formatRupiah(1000000), 'Rp 1.000.000');
      expect(formatRupiah(12345678), 'Rp 12.345.678');
    });

    test('angka negatif menaruh tanda minus di depan Rp', () {
      expect(formatRupiah(-25000), '-Rp 25.000');
    });
  });

  group('formatRupiahTanpaRp', () {
    test('hanya angka dengan titik pemisah', () {
      expect(formatAngka(1500000), '1.500.000');
      expect(formatAngka(0), '0');
    });
  });

  group('digitsToInt', () {
    test('membuang semua karakter non-angka', () {
      expect(digitsToInt('Rp 25.000'), 25000);
      expect(digitsToInt(''), 0);
      expect(digitsToInt('abc'), 0);
    });
  });
}
