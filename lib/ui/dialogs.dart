import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/pin.dart';
import 'common.dart';

// Setiap dialog memegang controller-nya sendiri sehingga controller baru dibuang
// setelah rute dialog benar-benar hilang (bukan saat animasi keluar masih jalan).

class BudgetLimitDialog extends StatefulWidget {
  const BudgetLimitDialog({super.key, required this.kategori, required this.batasSekarang});
  final Category kategori;
  final int? batasSekarang;

  @override
  State<BudgetLimitDialog> createState() => _BudgetLimitDialogState();
}

class _BudgetLimitDialogState extends State<BudgetLimitDialog> {
  late final _c = TextEditingController(text: angkaUntukField(widget.batasSekarang ?? 0));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Anggaran ${widget.kategori.name}'),
      content: TextField(
        key: const Key('budget-limit'),
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: const [RupiahInputFormatter()],
        decoration: const InputDecoration(labelText: 'Batas per bulan', prefixText: 'Rp '),
      ),
      actions: [
        if (widget.batasSekarang != null)
          TextButton(onPressed: () => Navigator.pop(context, 0), child: const Text('Hapus anggaran')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          key: const Key('budget-simpan'),
          onPressed: () => Navigator.pop(context, bacaNominal(_c.text) ?? 0),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

enum WalletAction { simpan, hapus }

class WalletEdit {
  const WalletEdit({
    required this.aksi,
    required this.nama,
    required this.saldo,
    required this.saldoDiubah,
    required this.alias,
    required this.ikutJatah,
  });
  final WalletAction aksi;
  final String nama;
  final int saldo;
  final bool saldoDiubah;
  final List<String> alias;
  final bool ikutJatah;
}

class WalletDialog extends StatefulWidget {
  const WalletDialog({super.key, required this.wallet, required this.saldoSekarang});

  /// null = dompet baru.
  final Wallet? wallet;
  final int saldoSekarang;

  @override
  State<WalletDialog> createState() => _WalletDialogState();
}

class _WalletDialogState extends State<WalletDialog> {
  late final _nama = TextEditingController(text: widget.wallet?.name ?? '');
  late final _saldo = TextEditingController(text: angkaUntukField(widget.saldoSekarang));
  late final _alias = TextEditingController(text: widget.wallet?.aliases.join(', ') ?? '');
  late bool _ikutJatah = widget.wallet?.countsInAllowance ?? true;
  bool _saldoDiubah = false;
  String? _galatNama;

  @override
  void dispose() {
    _nama.dispose();
    _saldo.dispose();
    _alias.dispose();
    super.dispose();
  }

  WalletEdit _hasil(WalletAction aksi) => WalletEdit(
        aksi: aksi,
        nama: _nama.text.trim(),
        saldo: bacaNominal(_saldo.text) ?? 0,
        saldoDiubah: _saldoDiubah,
        alias: [
          for (final a in _alias.text.split(','))
            if (a.trim().isNotEmpty) a.trim().toLowerCase()
        ],
        ikutJatah: _ikutJatah,
      );

  @override
  Widget build(BuildContext context) {
    final baru = widget.wallet == null;
    return AlertDialog(
      title: Text(baru ? 'Dompet baru' : 'Ubah dompet'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('dompet-nama'),
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'Nama dompet', errorText: _galatNama),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('dompet-saldo'),
              controller: _saldo,
              keyboardType: TextInputType.number,
              inputFormatters: const [RupiahInputFormatter()],
              onChanged: (_) => _saldoDiubah = true,
              decoration: InputDecoration(
                labelText: baru ? 'Saldo awal' : 'Saldo saat ini',
                prefixText: 'Rp ',
                helperText: baru ? null : 'Samakan dengan isi dompet sebenarnya',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('dompet-alias'),
              controller: _alias,
              decoration: const InputDecoration(
                labelText: 'Kata lain untuk catat cepat',
                helperText: 'Pisahkan dengan koma, mis. dana, wallet',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ikut jatah harian'),
              value: _ikutJatah,
              onChanged: (v) => setState(() => _ikutJatah = v),
            ),
          ],
        ),
      ),
      actions: [
        if (!baru)
          TextButton(
            onPressed: () => Navigator.pop(context, _hasil(WalletAction.hapus)),
            child: const Text('Hapus dompet'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          key: const Key('dompet-simpan'),
          onPressed: () {
            if (_nama.text.trim().isEmpty) {
              setState(() => _galatNama = 'Isi nama dompet');
              return;
            }
            Navigator.pop(context, _hasil(WalletAction.simpan));
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class TransferInput {
  const TransferInput(this.dari, this.ke, this.nominal);
  final int dari;
  final int ke;
  final int nominal;
}

class TransferDialog extends StatefulWidget {
  const TransferDialog({super.key, required this.wallets});
  final List<Wallet> wallets;

  @override
  State<TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<TransferDialog> {
  final _nominal = TextEditingController();
  late int _dari = widget.wallets[0].id;
  late int _ke = widget.wallets[1].id;
  String? _galat;

  @override
  void dispose() {
    _nominal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = [
      for (final w in widget.wallets)
        DropdownMenuItem(value: w.id, child: Text(w.name, overflow: TextOverflow.ellipsis)),
    ];
    return AlertDialog(
      title: const Text('Pindahkan saldo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            key: const Key('tf-dari'),
            isExpanded: true,
            initialValue: _dari,
            decoration: const InputDecoration(labelText: 'Dari'),
            items: item,
            onChanged: (v) => setState(() => _dari = v ?? _dari),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: const Key('tf-ke'),
            isExpanded: true,
            initialValue: _ke,
            decoration: const InputDecoration(labelText: 'Ke'),
            items: item,
            onChanged: (v) => setState(() => _ke = v ?? _ke),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('tf-nominal'),
            controller: _nominal,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            decoration: InputDecoration(labelText: 'Nominal', prefixText: 'Rp ', errorText: _galat),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            final n = bacaNominal(_nominal.text);
            if (n == null || n <= 0) return setState(() => _galat = 'Isi nominal');
            if (_dari == _ke) return setState(() => _galat = 'Dompet asal dan tujuan harus berbeda');
            Navigator.pop(context, TransferInput(_dari, _ke, n));
          },
          child: const Text('Pindahkan'),
        ),
      ],
    );
  }
}

class PinCreateDialog extends StatefulWidget {
  const PinCreateDialog({super.key});

  @override
  State<PinCreateDialog> createState() => _PinCreateDialogState();
}

class _PinCreateDialogState extends State<PinCreateDialog> {
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buat PIN'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('pin-baru'),
            controller: _baru,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(labelText: 'PIN (4 sampai 6 angka)'),
          ),
          TextField(
            key: const Key('pin-ulang'),
            controller: _ulang,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: InputDecoration(labelText: 'Ulangi PIN', errorText: _galat),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            if (!isValidPin(_baru.text)) return setState(() => _galat = 'PIN harus 4 sampai 6 angka');
            if (_baru.text != _ulang.text) return setState(() => _galat = 'PIN tidak sama');
            Navigator.pop(context, _baru.text);
          },
          child: const Text('Aktifkan'),
        ),
      ],
    );
  }
}

class PinRemoveDialog extends StatefulWidget {
  const PinRemoveDialog({super.key, required this.verifikasi});

  /// Mengembalikan true bila PIN benar (dan sudah dimatikan).
  final Future<bool> Function(String pin) verifikasi;

  @override
  State<PinRemoveDialog> createState() => _PinRemoveDialogState();
}

class _PinRemoveDialogState extends State<PinRemoveDialog> {
  final _c = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Matikan kunci PIN'),
      content: TextField(
        key: const Key('pin-sekarang'),
        controller: _c,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        decoration: InputDecoration(labelText: 'PIN saat ini', errorText: _galat),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(
          onPressed: () async {
            final nav = Navigator.of(context);
            final benar = await widget.verifikasi(_c.text);
            if (!mounted) return;
            if (!benar) return setState(() => _galat = 'PIN salah');
            nav.pop(true);
          },
          child: const Text('Matikan'),
        ),
      ],
    );
  }
}
