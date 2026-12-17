import 'models.dart';

/// Dompet bawaan saat aplikasi pertama dibuka. Pengguna bebas mengubahnya.
List<Wallet> defaultWallets() => const [
      Wallet(id: 1, name: 'Tunai', aliases: ['tunai', 'cash', 'kas']),
      Wallet(id: 2, name: 'Rekening Bank', aliases: [
        'bank', 'bca', 'bri', 'bni', 'mandiri', 'jago', 'rekening', 'atm',
        'cimb', 'btpn', 'seabank',
      ]),
      Wallet(id: 3, name: 'GoPay', aliases: ['gopay', 'go-pay', 'go pay']),
      Wallet(id: 4, name: 'OVO', aliases: ['ovo']),
      Wallet(id: 5, name: 'DANA', aliases: ['dana']),
      Wallet(id: 6, name: 'ShopeePay', aliases: ['shopeepay', 'spay', 'shopee pay']),
    ];

/// Kategori bawaan beserta kata kunci untuk parser. id 1-9 pengeluaran,
/// id 11-15 pemasukan.
List<Category> defaultCategories() => const [
      Category(id: 1, name: 'Makan & Minum', type: TxType.expense, keywords: [
        'makan', 'minum', 'kopi', 'ngopi', 'nasi', 'ayam', 'bakso', 'mie', 'mi',
        'soto', 'sate', 'warteg', 'resto', 'restoran', 'cafe', 'kafe', 'jajan',
        'snack', 'sarapan', 'lunch', 'dinner', 'boba', 'teh', 'es', 'roti',
        'gofood', 'grabfood', 'shopeefood', 'kfc', 'mcd', 'burger', 'pizza',
        'martabak', 'gorengan', 'nasgor', 'bubur', 'seblak', 'kue', 'susu',
        'sushi', 'bakery', 'jus', 'cemilan', 'camilan', 'lauk',
      ]),
      Category(id: 2, name: 'Transportasi', type: TxType.expense, keywords: [
        'bensin', 'pertamax', 'pertalite', 'solar', 'parkir', 'tol', 'grab',
        'gojek', 'gocar', 'goride', 'ojek', 'ojol', 'taksi', 'taxi', 'bus',
        'busway', 'transjakarta', 'krl', 'mrt', 'lrt', 'kereta', 'angkot',
        'ongkos', 'service', 'servis', 'oli', 'cuci motor', 'pesawat',
        'tiket pesawat',
      ]),
      Category(id: 3, name: 'Belanja', type: TxType.expense, keywords: [
        'belanja', 'indomaret', 'alfamart', 'supermarket', 'minimarket',
        'shopee', 'tokopedia', 'lazada', 'tiktokshop', 'blibli', 'baju',
        'sepatu', 'tas', 'kaos', 'celana', 'jaket', 'skincare', 'sabun',
        'shampoo', 'odol', 'sembako', 'beras', 'minyak', 'telur', 'sayur',
        'buah', 'pasar', 'groceries', 'hp', 'laptop', 'charger', 'headset',
        'kosmetik', 'parfum', 'sandal', 'kemeja', 'dress',
      ]),
      Category(id: 4, name: 'Tagihan', type: TxType.expense, keywords: [
        'listrik', 'token', 'pln', 'pdam', 'wifi', 'internet', 'indihome',
        'pulsa', 'kuota', 'paket data', 'bpjs', 'cicilan', 'kredit',
        'asuransi', 'pajak', 'iuran', 'tagihan',
      ]),
      Category(id: 5, name: 'Hiburan', type: TxType.expense, keywords: [
        'nonton', 'bioskop', 'film', 'netflix', 'spotify', 'youtube', 'game',
        'steam', 'konser', 'tiket konser', 'tiket bioskop', 'karaoke',
        'liburan', 'wisata', 'nongkrong', 'diamond', 'jalan jalan',
        'playstation', 'disney', 'vidio',
      ]),
      Category(id: 6, name: 'Kesehatan', type: TxType.expense, keywords: [
        'obat', 'dokter', 'apotek', 'vitamin', 'klinik', 'rumah sakit', 'rs',
        'periksa', 'gigi', 'masker', 'suplemen', 'check up',
      ]),
      Category(id: 7, name: 'Pendidikan', type: TxType.expense, keywords: [
        'buku', 'spp', 'kursus', 'fotokopi', 'ukt', 'les', 'alat tulis',
        'kuliah', 'sekolah', 'seminar', 'ujian', 'kelas', 'workshop', 'print',
        'skripsi',
      ]),
      Category(id: 8, name: 'Rumah', type: TxType.expense, keywords: [
        'kos', 'kost', 'kontrakan', 'sewa', 'galon', 'gas', 'elpiji',
        'perabot', 'laundry', 'sapu', 'pel', 'ember', 'lampu', 'kasur',
        'renovasi', 'perbaikan',
      ]),
      Category(id: 9, name: 'Lainnya', type: TxType.expense, keywords: [
        'sedekah', 'zakat', 'donasi', 'infak', 'infaq', 'amal', 'kado',
        'transfer', 'kirim', 'denda', 'titip', 'hadiah',
      ]),
      Category(id: 11, name: 'Gaji', type: TxType.income, keywords: [
        'gaji', 'gajian', 'honor', 'payroll', 'salary',
      ]),
      Category(id: 12, name: 'Bonus', type: TxType.income, keywords: [
        'bonus', 'thr', 'insentif', 'komisi', 'tunjangan',
      ]),
      Category(id: 13, name: 'Usaha', type: TxType.income, keywords: [
        'jualan', 'penjualan', 'untung', 'profit', 'omzet', 'freelance',
        'proyek', 'project', 'dagang', 'laba',
      ]),
      Category(id: 14, name: 'Hadiah', type: TxType.income, keywords: [
        'hadiah', 'dikasih', 'kado', 'angpao', 'ang pao', 'transferan',
      ]),
      Category(id: 15, name: 'Pemasukan Lain', type: TxType.income, keywords: [
        'cashback', 'refund', 'bunga', 'pemasukan lain', 'pemasukan',
      ]),
    ];

/// Id kategori cadangan bila pengguna tidak memilih apa pun.
const idKategoriLainnya = 9;
const idPemasukanLain = 15;
