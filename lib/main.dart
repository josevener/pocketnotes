import 'package:flutter/material.dart';

import 'app.dart';
import 'data/app_database.dart';
import 'data/repositories/folders_repository.dart';
import 'data/repositories/links_repository.dart';
import 'data/repositories/notes_repository.dart';
import 'services/link_metadata_fetcher.dart';
import 'services/security_service.dart';
import 'services/share_intake_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase();
  runApp(
    PocketNotesApp(
      database: database,
      foldersRepository: FoldersRepository(database),
      notesRepository: NotesRepository(database),
      linksRepository: LinksRepository(database),
      metadataFetcher: LinkMetadataFetcher(),
      securityService: SecurityService(),
      shareIntakeService: ShareIntakeService(),
    ),
  );
}
