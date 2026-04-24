import 'package:drift/drift.dart';

import '../app_database.dart';

class FoldersRepository {
  FoldersRepository(this._db);

  final AppDatabase _db;

  Stream<List<Folder>> watchFolders() {
    return (_db.select(_db.folders)..orderBy([(f) => OrderingTerm.asc(f.sortOrder)])).watch();
  }

  Future<List<Folder>> getFolders() {
    return (_db.select(_db.folders)..orderBy([(f) => OrderingTerm.asc(f.sortOrder)])).get();
  }
}
