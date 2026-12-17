import '../core/models.dart';
import '../core/settings.dart';
import '../core/snapshot.dart';

/// Penyimpanan data. Hanya operasi baca-tulis; semua perhitungan turunan
/// dilakukan di lapisan `core` dari [Snapshot].
abstract class Repo {
  Future<Snapshot> load();

  /// Menyimpan transaksi baru; id pada [tx] diabaikan dan id baru dikembalikan.
  Future<MoneyTx> addTx(MoneyTx tx);
  Future<void> updateTx(MoneyTx tx);
  Future<void> deleteTx(int id);

  /// Memasukkan kembali transaksi dengan id aslinya (untuk "Batalkan").
  Future<void> restoreTx(MoneyTx tx);

  Future<Wallet> addWallet(Wallet w);
  Future<void> updateWallet(Wallet w);

  /// false bila dompet masih dipakai transaksi (sebagai asal maupun tujuan).
  Future<bool> deleteWallet(int id);

  /// Batas 0 atau kurang menghapus anggaran kategori tersebut.
  Future<void> setBudget(Budget b);

  Future<void> saveSettings(AppSettings s);

  /// Mengganti seluruh data (pemulihan cadangan). PIN perangkat ini dipertahankan.
  Future<void> replaceAll(Snapshot s);

  Future<void> close();
}
