# MINTA

Pencatat uang yang menjawab satu pertanyaan: **hari ini boleh belanja berapa?**

Ketik satu kalimat seperti `kopi 18rb gopay`, MINTA mengisi nominal, kategori, dan
dompet sendiri. Beranda menampilkan **jatah aman per hari** sampai gajian berikutnya.

- Offline penuh: tanpa akun, tanpa iklan, tanpa izin internet.
- Semua data tersimpan di HP (SQLite). Cadangan lewat berkas JSON, ekspor lewat CSV.
- Versi 1.0 tidak memakai AI. Kalimat dibaca oleh parser lokal di HP.

## Fitur v1.0

| | |
|---|---|
| Catat cepat | `kopi 18rb gopay`, `gajian 5jt bca`, `topup gopay 50rb`, `bensin 30rb kemarin`; pratinjau dulu sebelum disimpan; koreksi kategori dipelajari |
| Jatah harian | (saldo − tagihan tetap − tabungan) ÷ hari sampai gajian |
| Dompet | Tunai, bank, e-wallet; transfer antar dompet; dompet tabungan bisa dikeluarkan dari jatah |
| Riwayat | Cari, saring jenis, geser untuk hapus dengan Batalkan, ketuk untuk ubah |
| Anggaran | Batas per kategori per bulan, peringatan di 80% dan 100% |
| Laporan | Per kategori, banding bulan lalu, tren 6 bulan |
| Keamanan | Kunci PIN 4–6 angka, terkunci lagi saat aplikasi ditinggalkan |
| Data | Ekspor CSV, cadangkan dan pulihkan JSON |

Belum ada di v1.0: notifikasi sistem, sidik jari, kode aktivasi per pembeli, AI cadangan
untuk kalimat yang tidak dikenali (rencana v1.1, lihat PRD).

## Menjalankan

Butuh Flutter 3.50.3 (stable).

```bash
flutter pub get
flutter run
```

## Menguji

```bash
flutter analyze
flutter test
```

Pengujian mencakup logika inti, kedua penyimpanan (satu kontrak untuk memori dan SQLite),
`AppState`, dan alur layar. Tes parser punya korpus 200 kalimat
(`test/core/parser_corpus.dart`); ambang lulusnya 90% dan akurasi saat ini tercetak di
keluaran `flutter test` ("Akurasi parser"). Korpus ditulis oleh pengembang, jadi angkanya
perlu dicek lagi dengan kalimat nyata dari pengguna.

## Membangun APK

Build lokal (kunci debug, hanya untuk uji coba, **jangan dijual**):

```bash
flutter build apk --release
```

### Menandatangani APK

APK yang dijual harus selalu ditandatangani **kunci rilis yang sama** supaya pembeli bisa
memperbarui aplikasi. Kunci ini tidak boleh masuk git dan tidak boleh hilang.

1. Buat kunci sekali saja, simpan berkasnya dan kata sandinya di tempat aman:

   ```bash
   keytool -genkeypair -v -keystore minta-rilis.jks -alias minta \
     -keyalg RSA -keysize 2048 -validity 10000
   ```

2. Build lokal dengan kunci itu: salin `minta-rilis.jks` ke `android/app/`, lalu buat
   `android/key.properties` (sudah masuk `.gitignore`):

   ```properties
   storeFile=app/minta-rilis.jks
   storePassword=...
   keyAlias=minta
   keyPassword=...
   ```

3. Build lewat GitHub Actions: isi empat *secret* di repositori
   (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
   `ANDROID_KEY_PASSWORD`; isi pertama dari `base64 -w0 minta-rilis.jks`), lalu dorong tag
   `v1.0.0`. Alur kerja membangun APK universal dan per-arsitektur, memeriksa bahwa APK
   tidak meminta izin internet, dan melampirkannya ke Release (draf).

## Struktur

```
lib/core/    logika murni Dart: saldo, jatah, anggaran, laporan, parser, CSV, cadangan, PIN
lib/data/    Repo (antarmuka), InMemoryRepo, SqliteRepo
lib/state/   AppState (ChangeNotifier) penghubung logika dan penyimpanan
lib/ui/      layar, dialog, komponen bersama
lib/platform berbagi dan memilih berkas (dibungkus supaya bisa diuji)
tool/        skrip pembuat ikon dan titik masuk demo web
legacy_python/  prototipe Python/Tkinter lama, tidak dipakai lagi
```

## Batasan yang perlu diketahui

- PIN mencegah orang lain mengintip lewat aplikasi. Data di HP **tidak dienkripsi**; orang
  yang punya akses penuh ke berkas aplikasi (HP di-root) tetap bisa membacanya.
- Cadangan otomatis Android sengaja dimatikan agar data tidak keluar dari HP. Kalau ganti
  HP, pindahkan data lewat Cadangkan data lalu Pulihkan dari cadangan.
- Jatah harian memakai tagihan tetap yang diisi manual, belum otomatis dari daftar tagihan.
- Parser hanya mengenal bahasa Indonesia dan kata kunci bawaan; nama toko yang belum
  dikenal dipilihkan kategorinya sekali oleh pengguna, lalu dipelajari.
