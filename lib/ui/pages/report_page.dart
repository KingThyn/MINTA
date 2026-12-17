import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/report.dart';
import '../../core/rupiah.dart';
import '../../state/app_state.dart';
import '../common.dart';
import '../theme.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTime? _bulan;

  DateTime _mulaiBulan(DateTime d) => DateTime(d.year, d.month, 1);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final sekarang = _mulaiBulan(state.today);
    final bulan = _bulan ?? sekarang;
    final txs = state.txs;
    final terawal = txs.isEmpty
        ? sekarang
        : _mulaiBulan(txs.map((t) => t.date).reduce((a, b) => a.isBefore(b) ? a : b));

    final bisaMundur = bulan.isAfter(terawal);
    final bisaMaju = bulan.isBefore(sekarang);

    final totals = monthlyTotals(txs, bulan, count: 6);
    final ini = totals.last;
    final lalu = totals[totals.length - 2];
    final banding = compareMonths(ini.expense, lalu.expense);
    final perKategori = expenseByCategory(txs, bulan);
    final totalKeluar = ini.expense;

    String? teksBanding;
    if (ini.expense > 0 || lalu.expense > 0) {
      if (lalu.expense == 0) {
        teksBanding = 'Bulan lalu belum ada pengeluaran';
      } else if (banding.delta == 0) {
        teksBanding = 'Sama seperti bulan lalu';
      } else {
        final persen = (banding.percent ?? 0).abs().round();
        teksBanding = '${banding.delta > 0 ? 'Naik' : 'Turun'} $persen% dari bulan lalu';
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              key: const Key('bulan-sebelumnya'),
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left),
              onPressed: bisaMundur ? () => setState(() => _bulan = addMonths(bulan, -1)) : null,
            ),
            Text(
              '${namaBulan(bulan.month)} ${bulan.year}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            IconButton(
              key: const Key('bulan-berikutnya'),
              tooltip: 'Bulan berikutnya',
              icon: const Icon(Icons.chevron_right),
              onPressed: bisaMaju ? () => setState(() => _bulan = addMonths(bulan, 1)) : null,
            ),
          ],
        ),
        Row(
          children: [
            Expanded(child: _Angka(label: 'Pemasukan', nilai: formatRupiah(ini.income), warna: scheme.income)),
            const SizedBox(width: 8),
            Expanded(child: _Angka(label: 'Pengeluaran', nilai: formatRupiah(ini.expense), warna: scheme.expense)),
          ],
        ),
        const SizedBox(height: 8),
        _Angka(
          label: 'Selisih',
          nilai: formatRupiah(ini.income - ini.expense),
          warna: ini.income - ini.expense < 0 ? scheme.expense : scheme.onSurface,
        ),
        if (teksBanding != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              teksBanding,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: banding.delta > 0 && lalu.expense > 0 ? scheme.expense : scheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text('Pengeluaran per kategori', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (perKategori.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Belum ada pengeluaran di bulan ini.'),
          )
        else
          for (final k in perKategori)
            _BarisKategori(
              nama: state.categoryById(k.categoryId)?.name ?? 'Tanpa kategori',
              total: k.total,
              persen: totalKeluar == 0 ? 0 : (k.total * 100 / totalKeluar).round(),
              bagian: totalKeluar == 0 ? 0 : k.total / totalKeluar,
            ),
        const SizedBox(height: 20),
        Text('6 bulan terakhir', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _Tren(data: totals),
      ],
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.nilai, required this.warna});
  final String label;
  final String nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 2),
            Text(nilai, style: TextStyle(color: warna, fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
      ),
    );
  }
}

class _BarisKategori extends StatelessWidget {
  const _BarisKategori({required this.nama, required this.total, required this.persen, required this.bagian});
  final String nama;
  final int total;
  final int persen;
  final double bagian;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ikonKategori(nama), size: 20, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(nama)),
              Text(formatRupiah(total), style: const TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(width: 48, child: Text('$persen%', textAlign: TextAlign.end)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: bagian.clamp(0.0, 1.0).toDouble(),
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

/// Diagram batang sederhana: hijau pemasukan, merah pengeluaran.
class _Tren extends StatelessWidget {
  const _Tren({required this.data});
  final List<MonthTotal> data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    var maks = 1;
    for (final m in data) {
      if (m.income > maks) maks = m.income;
      if (m.expense > maks) maks = m.expense;
    }
    const tinggi = 110.0;
    return Semantics(
      label: 'Diagram pemasukan dan pengeluaran enam bulan terakhir',
      child: Column(
        children: [
          SizedBox(
            height: tinggi,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final m in data)
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _Batang(tinggi: tinggi * m.income / maks, warna: scheme.income),
                        const SizedBox(width: 3),
                        _Batang(tinggi: tinggi * m.expense / maks, warna: scheme.expense),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final m in data)
                Expanded(
                  child: Text(
                    namaBulanPendek(m.month.month),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legenda(warna: scheme.income, teks: 'Pemasukan'),
              const SizedBox(width: 16),
              _Legenda(warna: scheme.expense, teks: 'Pengeluaran'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Batang extends StatelessWidget {
  const _Batang({required this.tinggi, required this.warna});
  final double tinggi;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: tinggi < 2 && tinggi > 0 ? 2 : tinggi,
        decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(3)),
      );
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.warna, required this.teks});
  final Color warna;
  final String teks;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: warna, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(teks, style: Theme.of(context).textTheme.labelSmall),
        ],
      );
}
