import 'package:flutter/services.dart' show SystemChrome, SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'platform/file_io.dart';
import 'state/app_state.dart';
import 'ui/pages/budget_page.dart';
import 'ui/pages/history_page.dart';
import 'ui/pages/home_page.dart';
import 'ui/pages/pin_screen.dart';
import 'ui/pages/report_page.dart';
import 'ui/pages/settings_page.dart';
import 'ui/pages/wallets_page.dart';
import 'ui/quick_add.dart';
import 'ui/theme.dart';

class MintaApp extends StatelessWidget {
  const MintaApp({super.key, required this.state, required this.fileIo});

  final AppState state;
  final FileIo fileIo;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        Provider<FileIo>.value(value: fileIo),
      ],
      child: MaterialApp(
        title: 'MINTA',
        debugShowCheckedModeBanner: false,
        theme: mintaTheme(Brightness.light),
        darkTheme: mintaTheme(Brightness.dark),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => LockGate(child: child ?? const SizedBox.shrink()),
        home: const AppShell(),
      ),
    );
  }
}

/// Menutup seluruh aplikasi dengan layar PIN bila terkunci, dan mengunci lagi
/// begitu aplikasi pindah ke latar belakang.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) context.read<AppState>().lock();
  }

  @override
  Widget build(BuildContext context) {
    final locked = context.select<AppState, bool>((s) => s.locked);
    return Stack(
      children: [
        // Offstage: halaman tetap hidup tetapi tidak digambar sama sekali.
        Offstage(offstage: locked, child: widget.child),
        if (locked) const Positioned.fill(child: PinScreen()),
      ],
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;

  static const _judul = ['MINTA', 'Riwayat', 'Anggaran', 'Laporan'];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    SystemChrome.setSystemUIOverlayStyle(
      scheme.brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );

    final Widget body = switch (_tab) {
      0 => HomePage(onSeeAll: () => setState(() => _tab = 1)),
      1 => const HistoryPage(),
      2 => const BudgetPage(),
      _ => const ReportPage(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(_judul[_tab], style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (state.settings.hasPin)
            IconButton(
              key: const Key('btn-kunci'),
              tooltip: 'Kunci sekarang',
              icon: const Icon(Icons.lock_outline),
              onPressed: state.lock,
            ),
          IconButton(
            key: const Key('btn-dompet'),
            tooltip: 'Dompet',
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const WalletsPage())),
          ),
          IconButton(
            key: const Key('btn-pengaturan'),
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
          ),
        ],
      ),
      body: body,
      floatingActionButton: _tab <= 1
          ? FloatingActionButton.extended(
              key: const Key('fab-catat'),
              onPressed: () => bukaCatatCepat(context),
              icon: const Icon(Icons.add),
              label: const Text('Catat'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.savings_outlined), selectedIcon: Icon(Icons.savings), label: 'Anggaran'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Laporan'),
        ],
      ),
    );
  }
}
