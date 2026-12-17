from datetime import datetime
import json
hari_ini = datetime.now().strftime("%d-%m-%Y")
tanggal = input(f"Masukan Tanggal | Enter : {hari_ini}").strip()
return hari_ini if not tanggal else tanggal