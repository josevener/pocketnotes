import 'package:drift/drift.dart';

import 'database_connection.dart';

part 'app_database.g.dart';

class Folders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80).unique()();
  TextColumn get color => text().withDefault(const Constant('#2f6f73'))();
  TextColumn get icon => text().withDefault(const Constant('folder'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 0, max: 160)();
  TextColumn get body => text().withDefault(const Constant(''))();
  IntColumn get folderId => integer().nullable().references(Folders, #id)();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Links extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get url => text()();
  TextColumn get normalizedUrl => text().unique()();
  TextColumn get title => text().withLength(min: 0, max: 240)();
  TextColumn get description => text().nullable()();
  TextColumn get faviconUrl => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  IntColumn get folderId => integer().nullable().references(Folders, #id)();
  TextColumn get userNote => text().withDefault(const Constant(''))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isReadLater => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
}

class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 48).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class NoteTags extends Table {
  IntColumn get noteId => integer().references(Notes, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId => integer().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {noteId, tagId};
}

class LinkTags extends Table {
  IntColumn get linkId => integer().references(Links, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId => integer().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {linkId, tagId};
}

class LinkVisits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get linkId => integer().references(Links, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get visitedAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [Folders, Notes, Links, Tags, NoteTags, LinkTags, LinkVisits])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await batch((batch) {
            batch.insertAll(folders, [
              FoldersCompanion.insert(name: 'Work', color: const Value('#2f6f73'), icon: const Value('work'), sortOrder: const Value(0)),
              FoldersCompanion.insert(name: 'Study', color: const Value('#5267a3'), icon: const Value('school'), sortOrder: const Value(1)),
              FoldersCompanion.insert(name: 'Personal', color: const Value('#9a5b42'), icon: const Value('person'), sortOrder: const Value(2)),
              FoldersCompanion.insert(name: 'Ideas', color: const Value('#8a6f2a'), icon: const Value('lightbulb'), sortOrder: const Value(3)),
              FoldersCompanion.insert(name: 'References', color: const Value('#506147'), icon: const Value('bookmark'), sortOrder: const Value(4)),
              FoldersCompanion.insert(name: 'Read Later', color: const Value('#7b4c78'), icon: const Value('schedule'), sortOrder: const Value(5)),
            ]);
          });
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(links, links.isArchived);
          }
        },
      );
}
