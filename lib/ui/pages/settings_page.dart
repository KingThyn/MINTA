import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/backup.dart';
import '../../platform/file_io.dart';
import '../../state/app_state.dart';
import '../../version.dart';
import '../common.dart';
import '../dialogs.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _payday;
  late final TextEditingController _bills;
  late final TextEditingController _savings;
  String? _galatPayday;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().settings;
    _payday = TextEditingController(text: '${s.paydayDay}');
    _bills = TextEditingController(text: angkaUntukField(s.fixedBills));
    _savings = TextEditingController(text: angkaUntukField(s.savings));
  }

  @override
  void dispose() {
    _payday.dispose();
    _bills.dispose();
    _savings.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final state = context.read<AppState>();
    final hari = int.tryParse(_payday.text.trim());
    if (hari == null || hari < 1 || hari > 31) {
      setState(() => _galatPayday = 'Isi tanggal 1 sampai 31');
      return;
    }
    await state.saveSettings(state.settings.copyWith(
      paydayDay: hari,
      fixedBills: bacaNominal(_bills.text) ?? 0,
      savings: bacaNominal(_savings.text) ?? 0,
    ));
    if (!mounted) return;
    Navigator.pop(context);
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  String get _tanggal => isoTanggal(context.read<AppState>().today);

  Future<void> _bagikan(String nama, String isi, String mime) async {
    final state = context.read<AppState>();
    final io = context.read<FileIo>();
    try {
      await state.keepUnlockedDuring(() => io.shareText(fileName: nama, content: isi, mimeType: mime));
    } catch (_) {
      if (mounted) _pesan('Gagal membagikan berkas. Coba lagi.');
    }
  }

  Future<void> _pulihkan() async {
    final state = context.read<AppState>();
    final io = context.read<FileIo>();
    final String? isi;
    try {
      isi = await state.keepUnlockedDuring(io.pickText);
    } on FormatException catch (e) {
      if (mounted) _pesan(e.message);
      return;
    } catch (_) {
      if (mounted) _pesan('Berkas tidak bisa dibaca.');
      return;
    }
    if (isi == null || !mounted) return;
    try {
      decodeBackup(isi); // tolak berkas rusak sebelum meminta konfirmasi
    } on BackupFormatException catch (e) {
      _pesan(e.message);
      return;
    }
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti semua data?'),
        content: const Text('Semua catatan, dompet, dan anggaran di HP ini akan diganti dengan isi berkas cadangan. Ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Pulihkan')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await state.restoreBackup(isi);
      if (mounted) _pesan('Data dipulihkan');
    } on BackupFormatException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Future<void> _aturPin(bool nyala) async {
    final state = context.read<AppState>();
    if (nyala) {
      final pin = await showDialog<String>(context: context, builder: (_) => const PinCreateDialog());
      if (pin == null) return;
      await state.setPin(pin);
      if (mounted) _pesan('PIN aktif. Aplikasi terkunci saat ditinggalkan.');
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => PinRemoveDialog(verifikasi: state.removePin),
      );
      if (ok == true && mounted) _pesan('Kunci PIN dimatikan');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tema = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Text('Jatah harian', style: tema.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Jatah = (saldo − tagihan tetap − tabungan) ÷ hari sampai gajian.',
            style: tema.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('set-payday'),
            controller: _payday,
            keyboardType: TextInputType.number,
            maxLength: 2,
            decoration: InputDecoration(
              labelText: 'Tanggal gajian tiap bulan',
              errorText: _galatPayday,
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('set-bills'),
            controller: _bills,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Tagihan tetap sebelum gajian',
              prefixText: 'Rp ',
              helperText: 'Kos, cicilan, listrik: yang pasti harus dibayar',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('set-savings'),
            controller: _savings,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Tabungan yang disisihkan',
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            key: const Key('set-simpan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _simpan,
            child: const Text('Simpan'),
          ),
          const SizedBox(height: 28),
          Text('Keamanan', style: tema.titleMedium),
          SwitchListTile(
            key: const Key('set-pin'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Kunci dengan PIN'),
            subtitle: const Text('Meminta PIN saat aplikasi dibuka. Mencegah orang lain mengintip, tapi data di HP tidak dienkripsi.'),
            value: state.settings.hasPin,
            onChanged: _aturPin,
          ),
          const SizedBox(height: 20),
          Text('Data', style: tema.titleMedium),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('Ekspor CSV'),
            subtitle: const Text('Untuk dibuka di Excel atau Google Sheets'),
            onTap: () => _bagikan('minta-transaksi-$_tanggal.csv', state.exportCsv(), 'text/csv'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cloud_upload_outlined),
            title: const Text('Cadangkan data'),
            subtitle: const Text('Simpan semua data ke satu berkas JSON'),
            onTap: () => _bagikan('minta-cadangan-$_tanggal.json', state.exportBackup(), 'application/json'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cloud_download_outlined),
            title: const Text('Pulihkan dari cadangan'),
            subtitle: const Text('Ganti semua data dengan isi berkas cadangan'),
            onTap: _pulihkan,
          ),
          const SizedBox(height: 20),
          Text('Tentang', style: tema.titleMedium),
          const SizedBox(height: 4),
          Text('MINTA $appVersion', style: tema.bodyMedium),
          const SizedBox(height: 4),
          Text(
            'Semua data hanya ada di HP ini. Tanpa akun, tanpa iklan, tanpa internet.',
            style: tema.bodySmall,
          ),
        ],
      ),
    );
  }
}
