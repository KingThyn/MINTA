const _bulanPanjang = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _bulanPendek = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];
const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String namaBulan(int bulan) => _bulanPanjang[bulan - 1];
String namaBulanPendek(int bulan) => _bulanPendek[bulan - 1];

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

/// Menggeser bulan; hari dipangkas bila bulan tujuan lebih pendek.
DateTime addMonths(DateTime d, int n) {
  final total = d.year * 12 + (d.month - 1) + n;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final day = d.day < daysInMonth(year, month) ? d.day : daysInMonth(year, month);
  return DateTime(year, month, day);
}

/// Tanggal gajian pertama yang jatuh SETELAH [today]. Tanggal 29-31 dipangkas
/// ke akhir bulan yang lebih pendek.
DateTime nextPayday(DateTime today, int paydayDay) {
  final t = dateOnly(today);
  DateTime pada(int year, int month) {
    final dim = daysInMonth(year, month);
    return DateTime(year, month, paydayDay < dim ? paydayDay : dim);
  }

  final bulanIni = pada(t.year, t.month);
  if (bulanIni.isAfter(t)) return bulanIni;
  final depan = addMonths(DateTime(t.year, t.month, 1), 1);
  return pada(depan.year, depan.month);
}

/// Jumlah hari dari hari ini (dihitung) sampai sebelum gajian berikutnya.
int daysUntilPayday(DateTime today, int paydayDay) {
  final a = nextPayday(today, paydayDay);
  final b = dateOnly(today);
  return DateTime.utc(a.year, a.month, a.day)
      .difference(DateTime.utc(b.year, b.month, b.day))
      .inDays;
}

String formatTanggal(DateTime d) => '${d.day} ${namaBulanPendek(d.month)} ${d.year}';

String formatTanggalPanjang(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${formatTanggal(d)}';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
