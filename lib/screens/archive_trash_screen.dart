import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../data/repositories/links_repository.dart';
import '../data/repositories/notes_repository.dart';
import '../widgets/action_feedback.dart';
import '../widgets/empty_state.dart';
import '../widgets/skeleton_list.dart';

class ArchiveTrashScreen extends StatefulWidget {
  const ArchiveTrashScreen({
    required this.notesRepository,
    required this.linksRepository,
    super.key,
  });

  final NotesRepository notesRepository;
  final LinksRepository linksRepository;

  @override
  State<ArchiveTrashScreen> createState() => _ArchiveTrashScreenState();
}

class _ArchiveTrashScreenState extends State<ArchiveTrashScreen> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, icon: Icon(Icons.archive_outlined), label: Text('Archive')),
              ButtonSegment(value: 1, icon: Icon(Icons.delete_outline), label: Text('Trash')),
            ],
            selected: {_tab},
            onSelectionChanged: (selection) => setState(() => _tab = selection.first),
          ),
        ),
        Expanded(
          child: _tab == 0
              ? _ArchiveList(
                  notesRepository: widget.notesRepository,
                  linksRepository: widget.linksRepository,
                )
              : _TrashList(
                  notesRepository: widget.notesRepository,
                  linksRepository: widget.linksRepository,
                ),
        ),
      ],
    );
  }
}

class _ArchiveList extends StatelessWidget {
  const _ArchiveList({
    required this.notesRepository,
    required this.linksRepository,
  });

  final NotesRepository notesRepository;
  final LinksRepository linksRepository;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Note>>(
      stream: notesRepository.watchArchivedNotes(),
      builder: (context, notesSnapshot) {
        return StreamBuilder<List<Link>>(
          stream: linksRepository.watchArchivedLinks(),
          builder: (context, linksSnapshot) {
            if (!notesSnapshot.hasData || !linksSnapshot.hasData) return const SkeletonList();

            final items = <_ArchiveItem>[
              ...notesSnapshot.data!.map(_ArchiveItem.note),
              ...linksSnapshot.data!.map(_ArchiveItem.link),
            ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.archive_outlined,
                title: 'Archive is empty',
                message: 'Archived notes and links will wait here until you need them again.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final note = item.note;
                if (note != null) {
                  return _RestoreTile(
                    icon: Icons.note_outlined,
                    title: note.title,
                    subtitle: note.body,
                    restoreLabel: 'Unarchive',
                    onRestore: () => _confirmAction(
                      context,
                      title: 'Unarchive note?',
                      message: 'This note will return to Home.',
                      actionLabel: 'Unarchive',
                      successMessage: 'Note unarchived',
                      onConfirmed: () => notesRepository.archive(note.id, false),
                    ),
                  );
                }

                final link = item.link!;
                return _RestoreTile(
                  icon: Icons.link,
                  title: link.title,
                  subtitle: link.normalizedUrl,
                  restoreLabel: 'Unarchive',
                  onRestore: () => _confirmAction(
                    context,
                    title: 'Unarchive link?',
                    message: 'This link will return to Home.',
                    actionLabel: 'Unarchive',
                    successMessage: 'Link unarchived',
                    onConfirmed: () => linksRepository.archive(link.id, false),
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

class _TrashList extends StatelessWidget {
  const _TrashList({
    required this.notesRepository,
    required this.linksRepository,
  });

  final NotesRepository notesRepository;
  final LinksRepository linksRepository;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Note>>(
      stream: notesRepository.watchDeletedNotes(),
      builder: (context, notesSnapshot) {
        return StreamBuilder<List<Link>>(
          stream: linksRepository.watchDeletedLinks(),
          builder: (context, linksSnapshot) {
            if (!notesSnapshot.hasData || !linksSnapshot.hasData) return const SkeletonList();

            final items = <_TrashItem>[
              ...notesSnapshot.data!.map(_TrashItem.note),
              ...linksSnapshot.data!.map(_TrashItem.link),
            ]..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));

            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.delete_outline,
                title: 'Trash is empty',
                message: 'Deleted notes and links can be restored from here.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final note = item.note;
                if (note != null) {
                  return _RestoreTile(
                    icon: Icons.note_outlined,
                    title: note.title,
                    subtitle: note.body,
                    onRestore: () => _confirmAction(
                      context,
                      title: 'Restore note?',
                      message: 'This note will return to Home.',
                      actionLabel: 'Restore',
                      successMessage: 'Note restored',
                      onConfirmed: () => notesRepository.restore(note.id),
                    ),
                  );
                }

                final link = item.link!;
                return _RestoreTile(
                  icon: Icons.link,
                  title: link.title,
                  subtitle: link.normalizedUrl,
                  onRestore: () => _confirmAction(
                    context,
                    title: 'Restore link?',
                    message: 'This link will return to Home.',
                    actionLabel: 'Restore',
                    successMessage: 'Link restored',
                    onConfirmed: () => linksRepository.restore(link.id),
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

class _RestoreTile extends StatelessWidget {
  const _RestoreTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onRestore,
    this.restoreLabel = 'Restore',
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String restoreLabel;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: colorScheme.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onRestore,
              icon: const Icon(Icons.restore),
              label: Text(restoreLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchiveItem {
  const _ArchiveItem._({this.note, this.link, required this.updatedAt});

  factory _ArchiveItem.note(Note note) => _ArchiveItem._(note: note, updatedAt: note.updatedAt);
  factory _ArchiveItem.link(Link link) => _ArchiveItem._(link: link, updatedAt: link.updatedAt);

  final Note? note;
  final Link? link;
  final DateTime updatedAt;
}

class _TrashItem {
  const _TrashItem._({this.note, this.link, required this.deletedAt});

  factory _TrashItem.note(Note note) => _TrashItem._(note: note, deletedAt: note.deletedAt ?? note.updatedAt);
  factory _TrashItem.link(Link link) => _TrashItem._(link: link, deletedAt: link.deletedAt ?? link.updatedAt);

  final Note? note;
  final Link? link;
  final DateTime deletedAt;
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
