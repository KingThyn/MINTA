import 'package:minta/data/in_memory_repo.dart';

import 'repo_contract.dart';

void main() {
  repoContract('InMemoryRepo', () async => InMemoryRepo());
}
