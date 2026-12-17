class AppSettings {
  const AppSettings({
    int paydayDay = 25,
    this.fixedBills = 0,
    this.savings = 0,
    this.pinHash,
    this.pinSalt,
    this.learned = const {},
  }) : paydayDay = paydayDay < 1 ? 1 : (paydayDay > 31 ? 31 : paydayDay);

  /// Tanggal gajian tiap bulan (1-31).
  final int paydayDay;

  /// Total tagihan tetap yang masih harus dibayar sebelum gajian.
  final int fixedBills;

  /// Jumlah yang ingin disisihkan dari saldo sebelum dibagi per hari.
  final int savings;

  final String? pinHash;
  final String? pinSalt;

  /// Aturan hasil belajar dari koreksi kategori: kata -> id kategori.
  final Map<String, int> learned;

  bool get hasPin => pinHash != null && pinSalt != null;

  AppSettings copyWith({
    int? paydayDay,
    int? fixedBills,
    int? savings,
    String? pinHash,
    String? pinSalt,
    bool clearPin = false,
    Map<String, int>? learned,
  }) =>
      AppSettings(
        paydayDay: paydayDay ?? this.paydayDay,
        fixedBills: fixedBills ?? this.fixedBills,
        savings: savings ?? this.savings,
        pinHash: clearPin ? null : (pinHash ?? this.pinHash),
        pinSalt: clearPin ? null : (pinSalt ?? this.pinSalt),
        learned: learned ?? this.learned,
      );

  Map<String, Object?> toMap() => {
        'paydayDay': paydayDay,
        'fixedBills': fixedBills,
        'savings': savings,
        'pinHash': pinHash,
        'pinSalt': pinSalt,
        'learned': learned,
      };

  factory AppSettings.fromMap(Map<String, Object?> m) {
    final raw = m['learned'];
    final learned = <String, int>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (k is String && v is num) learned[k] = v.toInt();
      });
    }
    return AppSettings(
      paydayDay: (m['paydayDay'] as num?)?.toInt() ?? 25,
      fixedBills: (m['fixedBills'] as num?)?.toInt() ?? 0,
      savings: (m['savings'] as num?)?.toInt() ?? 0,
      pinHash: m['pinHash'] as String?,
      pinSalt: m['pinSalt'] as String?,
      learned: learned,
    );
  }
}
