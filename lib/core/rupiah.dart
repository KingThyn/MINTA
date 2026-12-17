/// Angka dengan titik sebagai pemisah ribuan, mis. 1500000 -> "1.500.000".
String formatAngka(int nominal) {
  final digits = nominal.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return nominal < 0 ? '-$buf' : buf.toString();
}

/// Format rupiah, mis. 18500 -> "Rp 18.500"; negatif -> "-Rp 25.000".
String formatRupiah(int nominal) {
  if (nominal < 0) return '-Rp ${formatAngka(-nominal)}';
  return 'Rp ${formatAngka(nominal)}';
}

/// Membuang semua karakter non-angka lalu mengubahnya jadi int (kosong -> 0).
int digitsToInt(String teks) {
  final digits = teks.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.isEmpty ? 0 : int.parse(digits);
}
