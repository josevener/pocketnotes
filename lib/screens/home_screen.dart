import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../data/repositories/folders_repository.dart';
import '../data/repositories/links_repository.dart';
import '../data/repositories/notes_repository.dart';
import '../services/link_metadata_fetcher.dart';
import '../services/share_intake_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/link_card.dart';
import '../widgets/note_card.dart';
import '../widgets/skeleton_list.dart';
import 'link_editor_screen.dart';
import 'note_editor_screen.dart';
import 'web_view_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.foldersRepository,
    required this.notesRepository,
    required this.linksRepository,
    required this.metadataFetcher,
    required this.shareIntakeService,
    super.key,
  });

  final FoldersRepository foldersRepository;
  final NotesRepository notesRepository;
  final LinksRepository linksRepository;
  final LinkMetadataFetcher metadataFetcher;
  final ShareIntakeService shareIntakeService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  StreamSubscription<String>? _sharedUrlSubscription;
  var _query = '';
  var _tab = 0;

  @override
  void initState() {
    super.initState();
    widget.shareIntakeService.start();
    _sharedUrlSubscription = widget.shareIntakeService.sharedUrls.listen((url) {
      if (mounted) _openLinkEditor(initialUrl: url);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _sharedUrlSubscription?.cancel();
    widget.shareIntakeService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PocketNotes'),
        actions: [
          IconButton(
            tooltip: 'Favorites',
            onPressed: () => setState(() => _tab = 2),
            icon: const Icon(Icons.star_border),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search notes and links'),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _FilterChip(label: 'Recent notes', selected: _tab == 0, onSelected: () => setState(() => _tab = 0)),
                _FilterChip(label: 'Saved links', selected: _tab == 1, onSelected: () => setState(() => _tab = 1)),
                _FilterChip(label: 'Favorites', selected: _tab == 2, onSelected: () => setState(() => _tab = 2)),
                _FilterChip(label: 'Read later', selected: _tab == 3, onSelected: () => setState(() => _tab = 3)),
              ],
            ),
          ),
          Expanded(child: _buildContent()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateMenu,
        tooltip: 'Create',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildContent() {
    if (_tab == 0) return _NotesList(stream: widget.notesRepository.watchActiveNotes(query: _query), onEdit: _openNoteEditor, repository: widget.notesRepository);
    if (_tab == 1) return _LinksList(stream: widget.linksRepository.watchActiveLinks(query: _query), repository: widget.linksRepository, onOpen: _openWebView);
    if (_tab == 2) return _Favorites(notesRepository: widget.notesRepository, linksRepository: widget.linksRepository, onEditNote: _openNoteEditor, onOpenLink: _openWebView);
    return _LinksList(stream: widget.linksRepository.watchReadLater(), repository: widget.linksRepository, onOpen: _openWebView);
  }

  void _showCreateMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.note_add),
              title: const Text('Add note'),
              onTap: () {
                Navigator.pop(context);
                _openNoteEditor();
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_link),
              title: const Text('Save link'),
              onTap: () {
                Navigator.pop(context);
                _openLinkEditor();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openNoteEditor([Note? note]) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          notesRepository: widget.notesRepository,
          foldersRepository: widget.foldersRepository,
          note: note,
        ),
      ),
    );
  }

  Future<void> _openLinkEditor({String? initialUrl}) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LinkEditorScreen(
          linksRepository: widget.linksRepository,
          foldersRepository: widget.foldersRepository,
          metadataFetcher: widget.metadataFetcher,
          initialUrl: initialUrl,
        ),
      ),
    );
  }

  Future<void> _openWebView(Link link) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WebViewScreen(link: link, linksRepository: widget.linksRepository),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onSelected});

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onSelected()),
    );
  }
}

class _NotesList extends StatelessWidget {
  const _NotesList({required this.stream, required this.onEdit, required this.repository});

  final Stream<List<Note>> stream;
  final ValueChanged<Note?> onEdit;
  final NotesRepository repository;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Note>>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SkeletonList();
        final notes = snapshot.data!;
        if (notes.isEmpty) {
          return const EmptyState(icon: Icons.note_alt_outlined, title: 'No notes yet', message: 'Capture a thought, checklist, or idea.');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: notes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final note = notes[index];
            return NoteCard(
              note: note,
              onTap: () => onEdit(note),
              onArchive: () => repository.archive(note.id, true),
              onDelete: () => repository.softDelete(note.id),
            );
          },
        );
      },
    );
  }
}

class _LinksList extends StatelessWidget {
  const _LinksList({required this.stream, required this.repository, required this.onOpen});

  final Stream<List<Link>> stream;
  final LinksRepository repository;
  final ValueChanged<Link> onOpen;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Link>>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SkeletonList();
        final links = snapshot.data!;
        if (links.isEmpty) {
          return const EmptyState(icon: Icons.bookmark_add_outlined, title: 'No links saved', message: 'Save articles, videos, and references for later.');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: links.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final link = links[index];
            return LinkCard(link: link, onTap: () => onOpen(link), onDelete: () => repository.softDelete(link.id));
          },
        );
      },
    );
  }
}

class _Favorites extends StatelessWidget {
  const _Favorites({
    required this.notesRepository,
    required this.linksRepository,
    required this.onEditNote,
    required this.onOpenLink,
  });

  final NotesRepository notesRepository;
  final LinksRepository linksRepository;
  final ValueChanged<Note?> onEditNote;
  final ValueChanged<Link> onOpenLink;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Favorite notes', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(height: 180, child: _NotesList(stream: notesRepository.watchFavorites(), onEdit: onEditNote, repository: notesRepository)),
        const SizedBox(height: 16),
        Text('Favorite links', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(height: 360, child: _LinksList(stream: linksRepository.watchFavorites(), repository: linksRepository, onOpen: onOpenLink)),
      ],
    );
  }
}
