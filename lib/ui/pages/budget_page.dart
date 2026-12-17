import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/budget.dart';
import '../../core/date_utils.dart';
import '../../core/models.dart';
import '../../core/rupiah.dart';
import '../../state/app_state.dart';
import '../common.dart';
import '../dialogs.dart';
import '../theme.dart';

class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final bulan = '${namaBulan(state.today.month)} ${state.today.year}';
    final kategori = state.categories.where((c) => c.type == TxType.expense).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text(bulan, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Ketuk kategori untuk mengatur batas per bulan. Kamu diberi tahu saat pemakaian mencapai 80% dan 100%.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        for (final c in kategori) ...[
          _BarisAnggaran(
            kategori: c,
            budget: state.budgets.where((b) => b.categoryId == c.id).firstOrNull,
            state: state,
            scheme: scheme,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _BarisAnggaran extends StatelessWidget {
  const _BarisAnggaran({required this.kategori, required this.budget, required this.state, required this.scheme});

  final Category kategori;
  final Budget? budget;
  final AppState state;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final b = budget;
    final status = b == null ? null : state.budgetStatusFor(b);
    final warna = switch (status?.level) {
      BudgetLevel.over => scheme.expense,
      BudgetLevel.warning => scheme.warning,
      _ => scheme.primary,
    };
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _atur(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(ikonKategori(kategori.name), color: warna),
                  const SizedBox(width: 10),
                  Expanded(child: Text(kategori.name, style: Theme.of(context).textTheme.titleSmall)),
                  if (status == null)
                    Text('Belum diatur', style: Theme.of(context).textTheme.bodySmall)
                  else
                    Text(
                      status.remaining >= 0
                          ? 'Sisa ${formatRupiah(status.remaining)}'
                          : 'Lewat ${formatRupiah(-status.remaining)}',
                      style: TextStyle(color: warna, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              if (status != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: status.ratio.clamp(0.0, 1.0).toDouble(),
                    minHeight: 8,
                    color: warna,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 6),
                Text('${formatRupiah(status.spent)} dari ${formatRupiah(status.limit)}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _atur(BuildContext context) async {
    final hasil = await showDialog<int>(
      context: context,
      builder: (_) => BudgetLimitDialog(kategori: kategori, batasSekarang: budget?.monthlyLimit),
    );
    if (hasil != null) {
      await state.setBudget(Budget(categoryId: kategori.id, monthlyLimit: hasil));
    }
  }
}
