import 'package:flutter/material.dart';

import 'data/app_database.dart';
import 'data/repositories/folders_repository.dart';
import 'data/repositories/links_repository.dart';
import 'data/repositories/notes_repository.dart';
import 'screens/app_lock_gate.dart';
import 'screens/home_screen.dart';
import 'services/link_metadata_fetcher.dart';
import 'services/security_service.dart';
import 'services/share_intake_service.dart';

class PocketNotesApp extends StatelessWidget {
  const PocketNotesApp({
    required this.database,
    required this.foldersRepository,
    required this.notesRepository,
    required this.linksRepository,
    required this.metadataFetcher,
    required this.securityService,
    required this.shareIntakeService,
    super.key,
  });

  final AppDatabase database;
  final FoldersRepository foldersRepository;
  final NotesRepository notesRepository;
  final LinksRepository linksRepository;
  final LinkMetadataFetcher metadataFetcher;
  final SecurityService securityService;
  final ShareIntakeService shareIntakeService;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xff2f6f73);

    return MaterialApp(
      title: 'PocketNotes',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: _theme(Brightness.light, seed),
      darkTheme: _theme(Brightness.dark, seed),
      home: AppLockGate(
        securityService: securityService,
        childBuilder: (lockNow) => HomeScreen(
          foldersRepository: foldersRepository,
          notesRepository: notesRepository,
          linksRepository: linksRepository,
          metadataFetcher: metadataFetcher,
          securityService: securityService,
          shareIntakeService: shareIntakeService,
          onLockNow: lockNow,
        ),
      ),
    );
  }

  ThemeData _theme(Brightness brightness, Color seed) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: const AppBarTheme(centerTitle: false),
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
