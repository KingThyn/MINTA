
class DataFile:
    import json
    DATA_FILE = "data_transaksi.json"
    def muat_data():
        try:
            with open(DATA_FILE, "r") as f:
                json.load(f)
        except (FileNotFoundError, json.JSONDecodeError):
            return []
