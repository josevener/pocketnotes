import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../data/repositories/folders_repository.dart';
import '../data/repositories/links_repository.dart';
import '../data/repositories/notes_repository.dart';
import '../services/link_metadata_fetcher.dart';
import '../services/security_service.dart';
import '../services/share_intake_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/action_feedback.dart';
import '../widgets/link_card.dart';
import '../widgets/note_card.dart';
import '../widgets/skeleton_list.dart';
import 'archive_trash_screen.dart';
import 'link_editor_screen.dart';
import 'note_editor_screen.dart';
import 'security_screen.dart';
import 'web_view_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.foldersRepository,
    required this.notesRepository,
    required this.linksRepository,
    required this.metadataFetcher,
    required this.securityService,
    required this.shareIntakeService,
    required this.onLockNow,
    super.key,
  });

  final FoldersRepository foldersRepository;
  final NotesRepository notesRepository;
  final LinksRepository linksRepository;
  final LinkMetadataFetcher metadataFetcher;
  final SecurityService securityService;
  final ShareIntakeService shareIntakeService;
  final VoidCallback onLockNow;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  StreamSubscription<String>? _sharedUrlSubscription;
  var _query = '';
  var _tab = 0;
  var _section = 0;
  var _createMenuOpen = false;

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
      extendBody: true,
      appBar: AppBar(
        title: Text(_section == 0 ? 'PocketNotes' : 'Archive & Trash'),
        actions: [
          if (_section == 0)
            IconButton(
              tooltip: 'Favorites',
              onPressed: () => setState(() => _tab = 3),
              icon: const Icon(Icons.star_border),
            ),
          IconButton(
            tooltip: 'Security',
            onPressed: _openSecurity,
            icon: const Icon(Icons.lock_outline),
          ),
        ],
      ),
      body: Stack(
        children: [
          _section == 0
              ? _buildLibrary()
              : ArchiveTrashScreen(
                  notesRepository: widget.notesRepository,
                  linksRepository: widget.linksRepository,
                ),
          _buildCreateMenu(context),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Transform.translate(
        offset: const Offset(0, 10),
        child: FloatingActionButton(
          onPressed: _toggleCreateMenu,
          tooltip: 'Create',
          child: AnimatedRotation(
            turns: _createMenuOpen ? 0.125 : 0,
            duration: const Duration(milliseconds: 180),
            child: const Icon(Icons.add),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildLibrary() {
    return Column(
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
                _FilterChip(label: 'All', selected: _tab == 0, onSelected: () => setState(() => _tab = 0)),
                _FilterChip(label: 'Notes', selected: _tab == 1, onSelected: () => setState(() => _tab = 1)),
                _FilterChip(label: 'Links', selected: _tab == 2, onSelected: () => setState(() => _tab = 2)),
                _FilterChip(label: 'Favorites', selected: _tab == 3, onSelected: () => setState(() => _tab = 3)),
                _FilterChip(label: 'Read later', selected: _tab == 4, onSelected: () => setState(() => _tab = 4)),
              ],
            ),
          ),
          Expanded(child: _buildContent()),
        ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              Expanded(
                child: _BottomNavButton(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home,
                  label: 'Home',
                  selected: _section == 0,
                  onTap: () => setState(() {
                    _section = 0;
                    _createMenuOpen = false;
                  }),
                ),
              ),
              const SizedBox(width: 72),
              Expanded(
                child: _BottomNavButton(
                  icon: Icons.inventory_2_outlined,
                  selectedIcon: Icons.inventory_2,
                  label: 'Archive',
                  selected: _section == 1,
                  onTap: () => setState(() {
                    _section = 1;
                    _createMenuOpen = false;
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreateMenu(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      ignoring: !_createMenuOpen,
      child: AnimatedOpacity(
        opacity: _createMenuOpen ? 1 : 0,
        duration: const Duration(milliseconds: 160),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: _closeCreateMenu,
                child: ColoredBox(color: colorScheme.scrim.withValues(alpha: 0.08)),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 104 + MediaQuery.paddingOf(context).bottom,
              child: AnimatedSlide(
                offset: _createMenuOpen ? Offset.zero : const Offset(0, 0.16),
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CreateActionButton(
                      icon: Icons.note_add,
                      label: 'Notes',
                      onTap: () => _openFromCreateMenu(() => _openNoteEditor()),
                    ),
                    const SizedBox(height: 8),
                    _CreateActionButton(
                      icon: Icons.add_link,
                      label: 'Links',
                      onTap: () => _openFromCreateMenu(() => _openLinkEditor()),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_tab == 0) {
      return _AllRecordsList(
        notesStream: widget.notesRepository.watchActiveNotes(query: _query),
        linksStream: widget.linksRepository.watchActiveLinks(query: _query),
        notesRepository: widget.notesRepository,
        linksRepository: widget.linksRepository,
        onEditNote: _openNoteEditor,
        onOpenLink: _openWebView,
        onEditLink: _openExistingLinkEditor,
      );
    }
    if (_tab == 1) return _NotesList(stream: widget.notesRepository.watchActiveNotes(query: _query), onEdit: _openNoteEditor, repository: widget.notesRepository);
    if (_tab == 2) {
      return _LinksList(
        stream: widget.linksRepository.watchActiveLinks(query: _query),
        repository: widget.linksRepository,
        onOpen: _openWebView,
        onEdit: _openExistingLinkEditor,
      );
    }
    if (_tab == 3) {
      return _Favorites(
        notesRepository: widget.notesRepository,
        linksRepository: widget.linksRepository,
        onEditNote: _openNoteEditor,
        onOpenLink: _openWebView,
        onEditLink: _openExistingLinkEditor,
      );
    }
    return _LinksList(
      stream: widget.linksRepository.watchReadLater(),
      repository: widget.linksRepository,
      onOpen: _openWebView,
      onEdit: _openExistingLinkEditor,
    );
  }

  void _toggleCreateMenu() {
    setState(() => _createMenuOpen = !_createMenuOpen);
  }

  void _closeCreateMenu() {
    setState(() => _createMenuOpen = false);
  }

  void _openFromCreateMenu(Future<void> Function() open) {
    _closeCreateMenu();
    open();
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

  Future<void> _openExistingLinkEditor(Link link) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LinkEditorScreen(
          linksRepository: widget.linksRepository,
          foldersRepository: widget.foldersRepository,
          metadataFetcher: widget.metadataFetcher,
          link: link,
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

  Future<void> _openSecurity() {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SecurityScreen(
          securityService: widget.securityService,
          onLockNow: widget.onLockNow,
        ),
      ),
    );
  }
}

class _CreateActionButton extends StatelessWidget {
  const _CreateActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.primaryContainer,
      elevation: 8,
      shadowColor: colorScheme.shadow.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          width: 140,
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: colorScheme.onPrimaryContainer),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected ? colorScheme.primary : colorScheme.onSurfaceVariant;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: SizedBox(
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12)),
          ],
        ),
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
              onArchive: () => _confirmAction(
                context,
                title: 'Archive note?',
                message: 'You can restore this note from Archive later.',
                actionLabel: 'Archive',
                successMessage: 'Note archived',
                onConfirmed: () => repository.archive(note.id, true),
              ),
              onDelete: () => _confirmAction(
                context,
                title: 'Move note to trash?',
                message: 'You can restore this note from Trash later.',
                actionLabel: 'Move',
                successMessage: 'Note moved to trash',
                onConfirmed: () => repository.softDelete(note.id),
              ),
            );
          },
        );
      },
    );
  }
}

class _LinksList extends StatelessWidget {
  const _LinksList({required this.stream, required this.repository, required this.onOpen, required this.onEdit});

  final Stream<List<Link>> stream;
  final LinksRepository repository;
  final ValueChanged<Link> onOpen;
  final ValueChanged<Link> onEdit;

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
            return LinkCard(
              link: link,
              onTap: () => onOpen(link),
              onEdit: () => onEdit(link),
              onArchive: () => _confirmAction(
                context,
                title: 'Archive link?',
                message: 'You can restore this link from Archive later.',
                actionLabel: 'Archive',
                successMessage: 'Link archived',
                onConfirmed: () => repository.archive(link.id, true),
              ),
              onDelete: () => _confirmAction(
                context,
                title: 'Move link to trash?',
                message: 'You can restore this link from Trash later.',
                actionLabel: 'Move',
                successMessage: 'Link moved to trash',
                onConfirmed: () => repository.softDelete(link.id),
              ),
            );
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
    required this.onEditLink,
  });

  final NotesRepository notesRepository;
  final LinksRepository linksRepository;
  final ValueChanged<Note?> onEditNote;
  final ValueChanged<Link> onOpenLink;
  final ValueChanged<Link> onEditLink;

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
        SizedBox(
          height: 360,
          child: _LinksList(
            stream: linksRepository.watchFavorites(),
            repository: linksRepository,
            onOpen: onOpenLink,
            onEdit: onEditLink,
          ),
        ),
      ],
    );
  }
}

class _AllRecordsList extends StatelessWidget {
  const _AllRecordsList({
    required this.notesStream,
    required this.linksStream,
    required this.notesRepository,
    required this.linksRepository,
    required this.onEditNote,
    required this.onOpenLink,
    required this.onEditLink,
  });

  final Stream<List<Note>> notesStream;
  final Stream<List<Link>> linksStream;
  final NotesRepository notesRepository;
  final LinksRepository linksRepository;
  final ValueChanged<Note?> onEditNote;
  final ValueChanged<Link> onOpenLink;
  final ValueChanged<Link> onEditLink;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Note>>(
      stream: notesStream,
      builder: (context, notesSnapshot) {
        return StreamBuilder<List<Link>>(
          stream: linksStream,
          builder: (context, linksSnapshot) {
            if (!notesSnapshot.hasData || !linksSnapshot.hasData) return const SkeletonList();

            final records = <_RecordItem>[
              ...notesSnapshot.data!.map(_RecordItem.note),
              ...linksSnapshot.data!.map(_RecordItem.link),
            ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

            if (records.isEmpty) {
              return const EmptyState(
                icon: Icons.inbox_outlined,
                title: 'Nothing saved yet',
                message: 'Add a note or save a link to build your vault.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final record = records[index];
                final note = record.note;
                if (note != null) {
                  return NoteCard(
                    note: note,
                    onTap: () => onEditNote(note),
                    onArchive: () => _confirmAction(
                      context,
                      title: 'Archive note?',
                      message: 'You can restore this note from Archive later.',
                      actionLabel: 'Archive',
                      successMessage: 'Note archived',
                      onConfirmed: () => notesRepository.archive(note.id, true),
                    ),
                    onDelete: () => _confirmAction(
                      context,
                      title: 'Move note to trash?',
                      message: 'You can restore this note from Trash later.',
                      actionLabel: 'Move',
                      successMessage: 'Note moved to trash',
                      onConfirmed: () => notesRepository.softDelete(note.id),
                    ),
                  );
                }

                final link = record.link!;
                return LinkCard(
                  link: link,
                  onTap: () => onOpenLink(link),
                  onEdit: () => onEditLink(link),
                  onArchive: () => _confirmAction(
                    context,
                    title: 'Archive link?',
                    message: 'You can restore this link from Archive later.',
                    actionLabel: 'Archive',
                    successMessage: 'Link archived',
                    onConfirmed: () => linksRepository.archive(link.id, true),
                  ),
                  onDelete: () => _confirmAction(
                    context,
                    title: 'Move link to trash?',
                    message: 'You can restore this link from Trash later.',
                    actionLabel: 'Move',
                    successMessage: 'Link moved to trash',
                    onConfirmed: () => linksRepository.softDelete(link.id),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _RecordItem {
  const _RecordItem._({this.note, this.link, required this.updatedAt});

  factory _RecordItem.note(Note note) => _RecordItem._(note: note, updatedAt: note.updatedAt);
  factory _RecordItem.link(Link link) => _RecordItem._(link: link, updatedAt: link.updatedAt);

  final Note? note;
  final Link? link;
  final DateTime updatedAt;
}

Future<void> _confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String actionLabel,
  required String successMessage,
  required Future<void> Function() onConfirmed,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(actionLabel),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    await onConfirmed();
    if (context.mounted) {
      showActionFeedback(context, successMessage);
    }
  }
}
