import 'package:drift/drift.dart';

import '../../models/link_metadata.dart';
import '../app_database.dart';

class LinksRepository {
  LinksRepository(this._db);

  final AppDatabase _db;

  Stream<List<Link>> watchActiveLinks({String query = ''}) {
    final statement = _db.select(_db.links)
      ..where((l) => l.deletedAt.isNull() & l.isArchived.equals(false))
      ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]);

    final needle = query.trim();
    if (needle.isNotEmpty) {
      statement.where(
        (l) => l.title.like('%$needle%') | l.url.like('%$needle%') | l.userNote.like('%$needle%'),
      );
    }

    return statement.watch();
  }

  Stream<List<Link>> watchReadLater() {
    return (_db.select(_db.links)
          ..where((l) => l.deletedAt.isNull() & l.isArchived.equals(false) & l.isReadLater.equals(true))
          ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]))
        .watch();
  }

  Stream<List<Link>> watchFavorites() {
    return (_db.select(_db.links)
          ..where((l) => l.deletedAt.isNull() & l.isArchived.equals(false) & l.isFavorite.equals(true))
          ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]))
        .watch();
  }

  Stream<List<Link>> watchArchivedLinks() {
    return (_db.select(_db.links)
          ..where((l) => l.deletedAt.isNull() & l.isArchived.equals(true))
          ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]))
        .watch();
  }

  Stream<List<Link>> watchDeletedLinks() {
    return (_db.select(_db.links)
          ..where((l) => l.deletedAt.isNotNull())
          ..orderBy([(l) => OrderingTerm.desc(l.deletedAt)]))
        .watch();
  }

  Future<int> saveLink({
    int? id,
    required String url,
    required String userNote,
    int? folderId,
    List<String> tags = const [],
    bool isFavorite = false,
    bool isReadLater = false,
    LinkMetadata? metadata,
  }) {
    final now = DateTime.now();
    final normalized = normalizeUrl(url);
    final title = metadata?.title?.trim();
    final companion = LinksCompanion(
      id: id == null ? const Value.absent() : Value(id),
      url: Value(url.trim()),
      normalizedUrl: Value(normalized),
      title: Value((title == null || title.isEmpty) ? Uri.parse(normalized).host : title),
      description: Value(metadata?.description),
      faviconUrl: Value(metadata?.faviconUrl),
      imageUrl: Value(metadata?.imageUrl),
      folderId: Value(folderId),
      userNote: Value(userNote.trim()),
      isFavorite: Value(isFavorite),
      isReadLater: Value(isReadLater),
      updatedAt: Value(now),
      createdAt: id == null ? Value(now) : const Value.absent(),
    );

    return _db.transaction(() async {
      final linkId = await _db.into(_db.links).insertOnConflictUpdate(companion);
      await (_db.delete(_db.linkTags)..where((lt) => lt.linkId.equals(linkId))).go();
      for (final tagId in await _tagIds(tags)) {
        await _db.into(_db.linkTags).insert(LinkTagsCompanion.insert(linkId: linkId, tagId: tagId));
      }
      return linkId;
    });
  }

  Future<void> recordVisit(int linkId) async {
    final now = DateTime.now();
    await _db.into(_db.linkVisits).insert(LinkVisitsCompanion.insert(linkId: linkId, visitedAt: Value(now)));
    await (_db.update(_db.links)..where((l) => l.id.equals(linkId))).write(
      LinksCompanion(lastOpenedAt: Value(now), updatedAt: Value(now)),
    );
  }

  Future<void> softDelete(int id) {
    return (_db.update(_db.links)..where((l) => l.id.equals(id))).write(
      LinksCompanion(deletedAt: Value(DateTime.now()), updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> restore(int id) {
    return (_db.update(_db.links)..where((l) => l.id.equals(id))).write(
      LinksCompanion(
        deletedAt: const Value(null),
        isArchived: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archive(int id, bool archived) {
    return (_db.update(_db.links)..where((l) => l.id.equals(id))).write(
      LinksCompanion(isArchived: Value(archived), updatedAt: Value(DateTime.now())),
    );
  }

  static String normalizeUrl(String input) {
    final trimmed = input.trim();
    final uri = Uri.parse(trimmed.contains('://') ? trimmed : 'https://$trimmed');
    final normalized = uri.replace(
      scheme: uri.scheme.toLowerCase(),
      host: uri.host.toLowerCase(),
      fragment: '',
    );
    return normalized.toString();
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
