import 'package:minta/data/sqlite_repo.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'repo_contract.dart';

void main() {
  sqfliteFfiInit();
  repoContract('SqliteRepo', () => SqliteRepo.open(databaseFactoryFfi, inMemoryDatabasePath));
}
