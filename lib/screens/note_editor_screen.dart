import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../data/repositories/folders_repository.dart';
import '../data/repositories/notes_repository.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    required this.notesRepository,
    required this.foldersRepository,
    this.note,
    super.key,
  });

  final NotesRepository notesRepository;
  final FoldersRepository foldersRepository;
  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  final _tagsController = TextEditingController();
  int? _folderId;
  bool _pinned = false;
  bool _favorite = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _titleController = TextEditingController(text: note?.title);
    _bodyController = TextEditingController(text: note?.body);
    _folderId = note?.folderId;
    _pinned = note?.isPinned ?? false;
    _favorite = note?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'New note' : 'Edit note'),
        actions: [
          IconButton(
            tooltip: _pinned ? 'Unpin' : 'Pin',
            onPressed: () => setState(() => _pinned = !_pinned),
            icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
          ),
          IconButton(
            tooltip: _favorite ? 'Unfavorite' : 'Favorite',
            onPressed: () => setState(() => _favorite = !_favorite),
            icon: Icon(_favorite ? Icons.star : Icons.star_border),
          ),
          IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Folder>>(
            future: widget.foldersRepository.getFolders(),
            builder: (context, snapshot) {
              final folders = snapshot.data ?? [];
              return DropdownButtonFormField<int?>(
                initialValue: _folderId,
                decoration: const InputDecoration(labelText: 'Folder'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('No folder')),
                  ...folders.map((folder) => DropdownMenuItem(value: folder.id, child: Text(folder.name))),
                ],
                onChanged: (value) => setState(() => _folderId = value),
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            minLines: 12,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(labelText: 'Body', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tagsController,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Tags', hintText: 'work, ideas, reference'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    await widget.notesRepository.saveNote(
      id: widget.note?.id,
      title: _titleController.text,
      body: _bodyController.text,
      folderId: _folderId,
      tags: _splitTags(_tagsController.text),
      isPinned: _pinned,
      isFavorite: _favorite,
    );
    if (mounted) Navigator.of(context).pop();
  }

  List<String> _splitTags(String value) {
    return value.split(',').map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toList();
  }
}
