from FormatRupiah import format_rupiah
def cek_pengeluaran():
    print("=" * 45)
    print("              LAPORAN KEUANGAN")
    print("=" * 45)
    
    
    total_pengeluaran = sum[t['saldo'] for t in daftar_transaksi if t['tipe'] == "pengeluaran"]
    total_pemasukan = sum[t['saldo'] for t in daftar_transaksi if t['tipe'] == total_pemasukan]
    sisa_saldo = total_pemasukan - total_pengeluaran
    
    print(f"Total Pemasukan: " {format_rupiah(total_pemasukan)})
    print(f"Total Pengeluaran: " {format_rupiah(total_pengeluaran)})
    
    
cek_pengeluaran()