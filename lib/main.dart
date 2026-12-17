import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/sqlite_repo.dart';
import 'platform/file_io.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final repo = await SqliteRepo.openDefault();
    final state = AppState(repo);
    await state.init();
    runApp(MintaApp(state: state, fileIo: PluginFileIo()));
  } catch (e) {
    runApp(const _GagalBuka());
  }
}

class _GagalBuka extends StatelessWidget {
  const _GagalBuka();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'MINTA tidak bisa membuka datanya.\nCoba tutup lalu buka lagi. Bila tetap begini, pastikan ruang penyimpanan HP masih ada.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
