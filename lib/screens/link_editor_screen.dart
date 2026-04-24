import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../data/repositories/folders_repository.dart';
import '../data/repositories/links_repository.dart';
import '../models/link_metadata.dart';
import '../services/link_metadata_fetcher.dart';

class LinkEditorScreen extends StatefulWidget {
  const LinkEditorScreen({
    required this.linksRepository,
    required this.foldersRepository,
    required this.metadataFetcher,
    this.initialUrl,
    this.link,
    super.key,
  });

  final LinksRepository linksRepository;
  final FoldersRepository foldersRepository;
  final LinkMetadataFetcher metadataFetcher;
  final String? initialUrl;
  final Link? link;

  @override
  State<LinkEditorScreen> createState() => _LinkEditorScreenState();
}

class _LinkEditorScreenState extends State<LinkEditorScreen> {
  late final TextEditingController _urlController;
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagsController = TextEditingController();
  LinkMetadata? _metadata;
  int? _folderId;
  bool _favorite = false;
  bool _readLater = true;
  bool _loadingMetadata = false;

  @override
  void initState() {
    super.initState();
    final link = widget.link;
    _urlController = TextEditingController(text: widget.initialUrl ?? link?.url);
    _titleController.text = link?.title ?? '';
    _descriptionController.text = link?.description ?? '';
    _noteController.text = link?.userNote ?? '';
    _folderId = link?.folderId;
    _favorite = link?.isFavorite ?? false;
    _readLater = link?.isReadLater ?? true;
    if (link != null) {
      _metadata = LinkMetadata(
        title: link.title,
        description: link.description,
        imageUrl: link.imageUrl,
        faviconUrl: link.faviconUrl,
      );
    }
    if (widget.initialUrl != null && link == null) {
      _fetchMetadata();
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _noteController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metadata = _metadata;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.link == null ? 'Save link' : 'Edit link'),
        actions: [
          IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'URL',
              suffixIcon: IconButton(
                tooltip: 'Fetch preview',
                onPressed: _loadingMetadata ? null : _fetchMetadata,
                icon: _loadingMetadata
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.travel_explore),
              ),
            ),
            onChanged: _handleUrlChanged,
          ),
          const SizedBox(height: 12),
          if (metadata != null) _MetadataPreview(metadata: metadata),
          if (metadata != null) const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true),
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
            controller: _noteController,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(labelText: 'Remarks', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tagsController,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Tags', hintText: 'research, video, read later'),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _readLater,
            onChanged: (value) => setState(() => _readLater = value),
            title: const Text('Read later'),
            secondary: const Icon(Icons.schedule),
          ),
          SwitchListTile(
            value: _favorite,
            onChanged: (value) => setState(() => _favorite = value),
            title: const Text('Favorite'),
            secondary: const Icon(Icons.star_border),
          ),
        ],
      ),
    );
  }

  void _handleUrlChanged(String value) {
    final detected = widget.metadataFetcher.extractFirstUrl(value);
    if (detected != null && detected != value) {
      _urlController.text = detected;
      _urlController.selection = TextSelection.collapsed(offset: detected.length);
      _fetchMetadata();
    }
  }

  Future<void> _fetchMetadata() async {
    final detected = widget.metadataFetcher.extractFirstUrl(_urlController.text);
    if (detected == null) return;
    setState(() => _loadingMetadata = true);
    final metadata = await widget.metadataFetcher.fetch(detected);
    if (!mounted) return;
    setState(() {
      _urlController.text = detected;
      _metadata = metadata;
      if ((metadata.title ?? '').isNotEmpty) _titleController.text = metadata.title!;
      if ((metadata.description ?? '').isNotEmpty) _descriptionController.text = metadata.description!;
      _loadingMetadata = false;
    });
  }

  Future<void> _save() async {
    final url = widget.metadataFetcher.extractFirstUrl(_urlController.text);
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid link')));
      return;
    }

    await widget.linksRepository.saveLink(
      id: widget.link?.id,
      url: url,
      userNote: _noteController.text,
      folderId: _folderId,
      tags: _splitTags(_tagsController.text),
      isFavorite: _favorite,
      isReadLater: _readLater,
      metadata: LinkMetadata(
        title: _titleController.text,
        description: _descriptionController.text,
        imageUrl: _metadata?.imageUrl,
        faviconUrl: _metadata?.faviconUrl,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  List<String> _splitTags(String value) {
    return value.split(',').map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toList();
  }
}

class _MetadataPreview extends StatelessWidget {
  const _MetadataPreview({required this.metadata});

  final LinkMetadata metadata;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: metadata.imageUrl == null
                  ? const Icon(Icons.link)
                  : Image.network(metadata.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.link)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(metadata.title ?? 'Preview unavailable', maxLines: 2, overflow: TextOverflow.ellipsis),
                  if ((metadata.description ?? '').isNotEmpty)
                    Text(metadata.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
