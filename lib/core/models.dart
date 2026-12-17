enum TxType { expense, income, transfer }

class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    this.initialBalance = 0,
    this.aliases = const [],
    this.countsInAllowance = true,
  });

  final int id;
  final String name;
  final int initialBalance;

  /// Kata lain yang dikenali parser, mis. "gopay" untuk dompet "GoPay".
  final List<String> aliases;

  /// Apakah saldo dompet ini ikut dihitung dalam jatah harian.
  final bool countsInAllowance;

  Wallet copyWith({
    String? name,
    int? initialBalance,
    List<String>? aliases,
    bool? countsInAllowance,
  }) =>
      Wallet(
        id: id,
        name: name ?? this.name,
        initialBalance: initialBalance ?? this.initialBalance,
        aliases: aliases ?? this.aliases,
        countsInAllowance: countsInAllowance ?? this.countsInAllowance,
      );
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    this.keywords = const [],
  });

  final int id;
  final String name;

  /// Hanya [TxType.expense] atau [TxType.income].
  final TxType type;

  /// Kata kunci yang dikenali parser untuk kategori ini.
  final List<String> keywords;

  Category copyWith({String? name, List<String>? keywords}) => Category(
        id: id,
        name: name ?? this.name,
        type: type,
        keywords: keywords ?? this.keywords,
      );
}

class MoneyTx {
  const MoneyTx({
    required this.id,
    required this.type,
    required this.amount,
    required this.walletId,
    required this.date,
    this.toWalletId,
    this.categoryId,
    this.note = '',
  });

  final int id;
  final TxType type;

  /// Selalu positif, dalam rupiah bulat.
  final int amount;
  final int walletId;

  /// Dompet tujuan; hanya untuk [TxType.transfer].
  final int? toWalletId;
  final int? categoryId;
  final DateTime date;
  final String note;

  MoneyTx copyWith({
    int? id,
    TxType? type,
    int? amount,
    int? walletId,
    int? toWalletId,
    int? categoryId,
    DateTime? date,
    String? note,
  }) =>
      MoneyTx(
        id: id ?? this.id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        walletId: walletId ?? this.walletId,
        toWalletId: toWalletId ?? this.toWalletId,
        categoryId: categoryId ?? this.categoryId,
        date: date ?? this.date,
        note: note ?? this.note,
      );
}

class Budget {
  const Budget({required this.categoryId, required this.monthlyLimit});

  final int categoryId;
  final int monthlyLimit;
}
