import 'package:minta/core/defaults.dart';
import 'package:minta/core/quick_parser.dart';

/// Konteks parser standar: dompet dan kategori bawaan, dompet default Tunai (id 1),
/// "sekarang" = Kamis 17 Des 2026.
ParseContext makeCtx({
  DateTime? now,
  Map<String, int> learned = const {},
  int defaultWalletId = 1,
}) =>
    ParseContext(
      wallets: defaultWallets(),
      categories: defaultCategories(),
      learned: learned,
      now: now ?? DateTime(2026, 12, 17, 10, 0),
      defaultWalletId: defaultWalletId,
    );
