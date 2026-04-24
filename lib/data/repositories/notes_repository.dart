import 'package:drift/drift.dart';

import '../app_database.dart';

class NotesRepository {
  NotesRepository(this._db);

  final AppDatabase _db;

  Stream<List<Note>> watchActiveNotes({String query = ''}) {
    final statement = _db.select(_db.notes)
      ..where((n) => n.deletedAt.isNull() & n.isArchived.equals(false))
      ..orderBy([
        (n) => OrderingTerm.desc(n.isPinned),
        (n) => OrderingTerm.desc(n.updatedAt),
      ]);

    final needle = query.trim();
    if (needle.isNotEmpty) {
      statement.where((n) => n.title.like('%$needle%') | n.body.like('%$needle%'));
    }

    return statement.watch();
  }

  Stream<List<Note>> watchFavorites() {
    return (_db.select(_db.notes)
          ..where((n) => n.deletedAt.isNull() & n.isFavorite.equals(true))
          ..orderBy([(n) => OrderingTerm.desc(n.updatedAt)]))
        .watch();
  }

  Stream<List<Note>> watchArchivedNotes() {
    return (_db.select(_db.notes)
          ..where((n) => n.deletedAt.isNull() & n.isArchived.equals(true))
          ..orderBy([(n) => OrderingTerm.desc(n.updatedAt)]))
        .watch();
  }

  Stream<List<Note>> watchDeletedNotes() {
    return (_db.select(_db.notes)
          ..where((n) => n.deletedAt.isNotNull())
          ..orderBy([(n) => OrderingTerm.desc(n.deletedAt)]))
        .watch();
  }

  Future<int> saveNote({
    int? id,
    required String title,
    required String body,
    int? folderId,
    List<String> tags = const [],
    bool isPinned = false,
    bool isFavorite = false,
  }) {
    final now = DateTime.now();
    final companion = NotesCompanion(
      id: id == null ? const Value.absent() : Value(id),
      title: Value(title.trim().isEmpty ? 'Untitled note' : title.trim()),
      body: Value(body.trim()),
      folderId: Value(folderId),
      isPinned: Value(isPinned),
      isFavorite: Value(isFavorite),
      updatedAt: Value(now),
      createdAt: id == null ? Value(now) : const Value.absent(),
    );

    return _db.transaction(() async {
      final noteId = await _db.into(_db.notes).insertOnConflictUpdate(companion);
      await (_db.delete(_db.noteTags)..where((nt) => nt.noteId.equals(noteId))).go();
      for (final tagId in await _tagIds(tags)) {
        await _db.into(_db.noteTags).insert(NoteTagsCompanion.insert(noteId: noteId, tagId: tagId));
      }
      return noteId;
    });
  }

  Future<void> archive(int id, bool archived) {
    return (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
      NotesCompanion(isArchived: Value(archived), updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> softDelete(int id) {
    return (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
      NotesCompanion(deletedAt: Value(DateTime.now()), updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> restore(int id) {
    return (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
      NotesCompanion(
        deletedAt: const Value(null),
        isArchived: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<int>> _tagIds(List<String> tags) async {
    final ids = <int>[];
    for (final raw in tags) {
      final name = raw.trim().toLowerCase();
      if (name.isEmpty) continue;
      await _db.into(_db.tags).insert(TagsCompanion.insert(name: name), mode: InsertMode.insertOrIgnore);
      final tag = await (_db.select(_db.tags)..where((t) => t.name.equals(name))).getSingle();
      ids.add(tag.id);
    }
    return ids.toSet().toList();
  }
}
