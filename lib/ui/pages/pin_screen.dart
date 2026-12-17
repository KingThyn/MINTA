import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _pin = '';
  bool _salah = false;

  void _tambah(String d) {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      _salah = false;
    });
  }

  void _hapus() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _salah = false;
    });
  }

  void _buka() {
    final ok = context.read<AppState>().unlock(_pin);
    if (!ok) {
      setState(() {
        _salah = true;
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 40, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text('Masukkan PIN', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 20,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 6; i++)
                          Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _pin.length ? scheme.primary : scheme.outlineVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 32,
                    child: Center(
                      child: _salah
                          ? Text('PIN salah', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600))
                          : null,
                    ),
                  ),
                  for (final baris in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ])
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [for (final d in baris) _Tombol(label: d, onTap: () => _tambah(d))],
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(width: 88),
                      _Tombol(label: '0', onTap: () => _tambah('0')),
                      SizedBox(
                        width: 88,
                        height: 72,
                        // Tanpa tooltip: layar ini berada di luar Navigator, jadi tanpa Overlay.
                        child: Semantics(
                          label: 'Hapus satu angka',
                          button: true,
                          excludeSemantics: true,
                          child: IconButton(
                            key: const Key('pin-hapus'),
                            icon: const Icon(Icons.backspace_outlined),
                            onPressed: _hapus,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('pin-buka'),
                      onPressed: _pin.length >= 4 ? _buka : null,
                      child: const Text('Buka'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tombol extends StatelessWidget {
  const _Tombol({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 72,
      child: TextButton(
        onPressed: onTap,
        child: Text(label, style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}
