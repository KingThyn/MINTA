from MuatData import DataFile
import json
def simpan_data():
    with open(DataFile.DATA_FILE, "w") as f:
        json.dump(DataFile.DATA_FILE, f)