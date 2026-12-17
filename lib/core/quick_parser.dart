import 'date_utils.dart';
import 'models.dart';

enum ParseFlag {
  /// Ada lebih dari satu angka yang mirip nominal; yang pertama dipakai.
  multipleAmounts,

  /// Dompet asal transfer ditebak dari dompet default.
  sourceAssumed,
}

class ParseContext {
  const ParseContext({
    required this.wallets,
    required this.categories,
    required this.now,
    required this.defaultWalletId,
    this.learned = const {},
  });

  final List<Wallet> wallets;
  final List<Category> categories;

  /// Aturan hasil belajar dari koreksi pengguna: kata -> id kategori.
  final Map<String, int> learned;
  final DateTime now;
  final int defaultWalletId;
}

class ParsedEntry {
  const ParsedEntry({
    required this.type,
    required this.amount,
    required this.walletId,
    required this.date,
    required this.note,
    this.toWalletId,
    this.categoryId,
    this.flags = const {},
  });

  final TxType type;
  final int? amount;
  final int walletId;
  final int? toWalletId;
  final int? categoryId;
  final DateTime date;
  final String note;
  final Set<ParseFlag> flags;

  bool get isComplete {
    if (amount == null || amount! <= 0) return false;
    if (type == TxType.transfer) return toWalletId != null && toWalletId != walletId;
    return true;
  }

  /// True bila parser lokal tidak bisa menentukan kategori (kandidat AI cadangan).
  bool get needsAi => type != TxType.transfer && categoryId == null;
}

// ---------------------------------------------------------------- nominal

final _amountRe = RegExp(
  r'(?<![\w.,])(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d+(?:[.,]\d+)?)\s*(rb|ribu|rebu|k|jt|juta)?(?![a-z0-9])(?:,-)?',
);
final _wordAmountRe = RegExp(
  r'(?<![a-z])(sejuta|setengah\s+juta|seribu|seratus\s+ribu)(?![a-z])',
);
final _thousandsRe = RegExp(r'^\d{1,3}([.,]\d{3})+$');
final _quantityAfterRe = RegExp(
  r'^\s*(?:gram|gr|kg|g|liter|ltr|l|ml|pcs|porsi|buah|ekor|gelas|botol|bungkus|biji|lembar|orang|hari|menit|jam|km)(?![a-z])',
);
final _dateBeforeRe = RegExp(r'(?:tanggal|tgl)\.?\s*$');

class _Amt {
  _Amt(this.start, this.end, this.value, this.strong);
  final int start, end, value;
  final bool strong;
}

int? _numberValue(String numText, String? unit) {
  if (unit != null) {
    if (numText.split(RegExp(r'[.,]')).length > 2) return null;
    final d = double.tryParse(numText.replaceAll(',', '.'));
    if (d == null) return null;
    final mult = (unit == 'jt' || unit == 'juta') ? 1000000 : 1000;
    return (d * mult).round();
  }
  if (_thousandsRe.hasMatch(numText)) {
    return int.parse(numText.replaceAll(RegExp(r'[.,]'), ''));
  }
  if (RegExp(r'^\d+$').hasMatch(numText)) return int.parse(numText);
  return null;
}

List<_Amt> _findAmounts(String lower) {
  final hasil = <_Amt>[];
  for (final m in _amountRe.allMatches(lower)) {
    if (_dateBeforeRe.hasMatch(lower.substring(0, m.start))) continue;
    if (_quantityAfterRe.hasMatch(lower.substring(m.end))) continue;
    final unit = m.group(2);
    final value = _numberValue(m.group(1)!, unit);
    if (value == null || value <= 0) continue;
    final hasRp = lower.substring(m.start, m.end).trimLeft().startsWith('rp');
    final strong = unit != null || hasRp;
    if (!strong && value < 500) continue; // jumlah barang, nomor, dsb.
    hasil.add(_Amt(m.start, m.end, value, strong));
  }
  for (final m in _wordAmountRe.allMatches(lower)) {
    final w = m.group(1)!.replaceAll(RegExp(r'\s+'), ' ');
    final value = switch (w) {
      'sejuta' => 1000000,
      'setengah juta' => 500000,
      'seribu' => 1000,
      _ => 100000,
    };
    hasil.add(_Amt(m.start, m.end, value, true));
  }
  hasil.sort((a, b) => a.start.compareTo(b.start));
  return hasil;
}

// ---------------------------------------------------------------- tanggal

class _DateHit {
  _DateHit(this.start, this.end, this.date);
  final int start, end;
  final DateTime date;
}

_DateHit? _findDate(String lower, DateTime now) {
  final today = dateOnly(now);
  DateTime minus(int n) => DateTime(today.year, today.month, today.day - n);

  var m = RegExp(r'(?<![a-z])kemarin\s+lusa(?![a-z])').firstMatch(lower);
  if (m != null) return _DateHit(m.start, m.end, minus(2));
  m = RegExp(r'(?<![a-z])kemarin(?![a-z])').firstMatch(lower);
  if (m != null) return _DateHit(m.start, m.end, minus(1));
  m = RegExp(r'(\d+)\s*hari\s*(?:yang\s*)?lalu(?![a-z])').firstMatch(lower);
  if (m != null) return _DateHit(m.start, m.end, minus(int.parse(m.group(1)!)));
  m = RegExp(r'(?<![a-z])(?:tanggal|tgl)\.?\s*(\d{1,2})(?![0-9])').firstMatch(lower);
  if (m != null) {
    final day = int.parse(m.group(1)!);
    if (day >= 1 && day <= daysInMonth(today.year, today.month)) {
      var d = DateTime(today.year, today.month, day);
      if (d.isAfter(today)) {
        final prev = addMonths(DateTime(today.year, today.month, 1), -1);
        final pd = day <= daysInMonth(prev.year, prev.month)
            ? day
            : daysInMonth(prev.year, prev.month);
        d = DateTime(prev.year, prev.month, pd);
      }
      return _DateHit(m.start, m.end, d);
    }
    return null;
  }
  m = RegExp(
          r'(?<![a-z])(?:hari\s+ini|tadi(?:\s+(?:pagi|siang|sore|malam))?|barusan)(?![a-z])')
      .firstMatch(lower);
  if (m != null) return _DateHit(m.start, m.end, today);
  return null;
}

// ---------------------------------------------------------------- dompet

class _Mention {
  _Mention(this.wallet, this.start, this.end);
  final Wallet wallet;
  final int start, end;
}

List<_Mention> _findMentions(String lower, List<Wallet> wallets) {
  final semua = <_Mention>[];
  for (final w in wallets) {
    final alias = {w.name.toLowerCase(), ...w.aliases.map((a) => a.toLowerCase())};
    for (final a in alias) {
      if (a.trim().isEmpty) continue;
      final re = RegExp('(?<![a-z0-9])${RegExp.escape(a)}(?![a-z0-9])');
      for (final m in re.allMatches(lower)) {
        semua.add(_Mention(w, m.start, m.end));
      }
    }
  }
  semua.sort((a, b) {
    final c = a.start.compareTo(b.start);
    return c != 0 ? c : (b.end - b.start).compareTo(a.end - a.start);
  });
  final hasil = <_Mention>[];
  var batas = -1;
  for (final m in semua) {
    if (m.start < batas) continue;
    hasil.add(m);
    batas = m.end;
  }
  return hasil;
}

class _TransferPlan {
  _TransferPlan(this.from, this.to, this.assumed);
  final int from, to;
  final bool assumed;
}

_TransferPlan? _planTransfer(String lower, List<_Mention> mentions, ParseContext ctx) {
  final distinct = <Wallet>[];
  for (final m in mentions) {
    if (!distinct.any((w) => w.id == m.wallet.id)) distinct.add(m.wallet);
  }
  if (distinct.isEmpty) return null;

  bool has(String pattern) => RegExp('(?<![a-z])(?:$pattern)(?![a-z])').hasMatch(lower);
  final topup = has(r'top\s*up|isi\s+saldo');
  final tarik = has('tarik');
  final setor = has('setor');
  final pindah = has(r'transfer|tf|pindah|pindahkan|kirim');

  Wallet? cash;
  for (final w in ctx.wallets) {
    if (w.aliases.map((a) => a.toLowerCase()).contains('tunai') ||
        w.name.toLowerCase() == 'tunai') {
      cash = w;
      break;
    }
  }
  int firstOther(int notId, {bool notCash = false}) {
    for (final w in ctx.wallets) {
      if (w.id == notId) continue;
      if (notCash && cash != null && w.id == cash.id) continue;
      return w.id;
    }
    return notId;
  }

  int sourceDefault(int dest, {bool notCash = false}) {
    final d = ctx.defaultWalletId;
    final dOk = d != dest && !(notCash && cash != null && d == cash.id);
    return dOk ? d : firstOther(dest, notCash: notCash);
  }

  if (distinct.length >= 2) {
    Wallet? from, to;
    for (final m in mentions) {
      final before = lower.substring(0, m.start);
      if (from == null && RegExp(r'(?<![a-z])dari\s+$').hasMatch(before)) from = m.wallet;
      if (to == null && RegExp(r'(?<![a-z])ke\s+$').hasMatch(before)) to = m.wallet;
    }
    final signal = from != null || to != null || topup || tarik || setor || pindah;
    if (!signal) return null;
    if (from == null && to == null) {
      from = distinct[0];
      to = distinct[1];
    } else if (from != null && to == null) {
      to = distinct.firstWhere((w) => w.id != from!.id);
    } else if (to != null && from == null) {
      from = distinct.firstWhere((w) => w.id != to!.id);
    }
    if (from!.id == to!.id) return null;
    return _TransferPlan(from.id, to.id, false);
  }

  final w = distinct.single;
  final isCash = cash != null && w.id == cash.id;
  if (topup) {
    return _TransferPlan(sourceDefault(w.id), w.id, true);
  }
  if (tarik) {
    if (isCash) return _TransferPlan(sourceDefault(w.id, notCash: true), w.id, true);
    if (cash != null) return _TransferPlan(w.id, cash.id, false);
  }
  if (setor) {
    if (isCash) return _TransferPlan(w.id, sourceDefault(w.id, notCash: true), true);
    if (cash != null) return _TransferPlan(cash.id, w.id, false);
  }
  return null;
}

// ---------------------------------------------------------------- jenis & kategori

const _incomeWords = {
  'gaji', 'gajian', 'honor', 'payroll', 'salary', 'bonus', 'thr', 'insentif',
  'komisi', 'tunjangan', 'jualan', 'penjualan', 'omzet', 'untung', 'profit',
  'laba', 'freelance', 'dapat', 'dapet', 'terima', 'diterima', 'nerima',
  'pemasukan', 'hadiah', 'dikasih', 'dikirimi', 'angpao', 'cashback',
  'refund', 'transferan',
};
const _expenseVerbs = {
  'bayar', 'bayarin', 'beli', 'belanja', 'traktir', 'donasi', 'sedekah',
  'zakat', 'kirim',
};

String _norm(String s) =>
    ' ${s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim()} ';

int? _pickCategory(String lower, TxType type, ParseContext ctx) {
  final teks = _norm(lower);
  final pool = ctx.categories.where((c) => c.type == type).toList();
  if (pool.isEmpty) return null;

  // 1. aturan hasil belajar (kata terpanjang menang)
  int? learnedId;
  var learnedLen = 0;
  ctx.learned.forEach((kata, id) {
    final k = _norm(kata);
    if (k.trim().isEmpty || !teks.contains(k)) return;
    if (!pool.any((c) => c.id == id)) return;
    if (k.trim().length > learnedLen) {
      learnedLen = k.trim().length;
      learnedId = id;
    }
  });
  if (learnedId != null) return learnedId;

  // 2. kata kunci bawaan: jumlah panjang kata kunci yang cocok; seri -> urutan daftar
  int? terbaik;
  var skorTerbaik = 0;
  for (final c in pool) {
    var skor = 0;
    for (final kw in c.keywords) {
      final k = _norm(kw);
      if (k.trim().isEmpty) continue;
      if (teks.contains(k)) skor += k.trim().length;
    }
    if (skor > skorTerbaik) {
      skorTerbaik = skor;
      terbaik = c.id;
    }
  }
  return terbaik;
}

// ---------------------------------------------------------------- utama

ParsedEntry parseQuickEntry(String input, ParseContext ctx) {
  final raw = input.trim();
  final lower = raw.toLowerCase();
  final text = raw.length == lower.length ? raw : lower;
  final removed = List<bool>.filled(lower.length, false);
  void remove(int s, int e) {
    for (var i = s; i < e && i < removed.length; i++) {
      removed[i] = true;
    }
  }

  final flags = <ParseFlag>{};

  // nominal
  final cands = _findAmounts(lower);
  final strong = cands.where((a) => a.strong).toList();
  final weak = cands.where((a) => !a.strong).toList();
  final _Amt? chosen = strong.isNotEmpty ? strong.first : (weak.isNotEmpty ? weak.first : null);
  if (strong.length > 1 || (strong.isEmpty && weak.length > 1)) {
    flags.add(ParseFlag.multipleAmounts);
  }
  if (chosen != null) remove(chosen.start, chosen.end);

  // tanggal
  final hit = _findDate(lower, ctx.now);
  if (hit != null) remove(hit.start, hit.end);
  final date = hit?.date ?? dateOnly(ctx.now);

  // dompet / transfer
  final mentions = _findMentions(lower, ctx.wallets);
  for (final m in mentions) {
    remove(m.start, m.end);
    final conn = RegExp(r'(?:pakai|pake|via|lewat|dengan|dari|ke|di)\s+$')
        .firstMatch(lower.substring(0, m.start));
    if (conn != null) remove(conn.start, m.start);
  }
  final plan = _planTransfer(lower, mentions, ctx);

  late final TxType type;
  late final int walletId;
  int? toWalletId;
  int? categoryId;

  if (plan != null) {
    type = TxType.transfer;
    walletId = plan.from;
    toWalletId = plan.to;
    if (plan.assumed) flags.add(ParseFlag.sourceAssumed);
  } else {
    final tokens = _norm(lower).trim().split(' ').toSet();
    final income = tokens.any(_incomeWords.contains) && !tokens.any(_expenseVerbs.contains);
    type = income ? TxType.income : TxType.expense;
    walletId = mentions.isNotEmpty ? mentions.first.wallet.id : ctx.defaultWalletId;
    categoryId = _pickCategory(lower, type, ctx);
  }

  // catatan
  final sisa = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (!removed[i]) sisa.write(text[i]);
  }
  var note = sisa
      .toString()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s,.\-:;]+|[\s,.\-:;]+$'), '');
  if (note.isNotEmpty) note = note[0].toUpperCase() + note.substring(1);

  return ParsedEntry(
    type: type,
    amount: chosen?.value,
    walletId: walletId,
    toWalletId: toWalletId,
    categoryId: categoryId,
    date: date,
    note: note,
    flags: flags,
  );
}

const _learnStop = {
  'beli', 'bayar', 'di', 'ke', 'dari', 'untuk', 'buat', 'dan', 'sama', 'yang',
  'pakai', 'pake',
};

/// Kata dari catatan yang layak dipelajari sebagai aturan kategori pribadi.
String? learnKeyword(String note) {
  final tokens = RegExp(r'[a-z0-9]+').allMatches(note.toLowerCase()).map((m) => m.group(0)!);
  for (final t in tokens) {
    if (t.length >= 3 && !_learnStop.contains(t)) return t;
  }
  return null;
}
