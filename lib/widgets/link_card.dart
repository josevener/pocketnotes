import 'package:flutter/material.dart';

import '../data/app_database.dart';

class LinkCard extends StatelessWidget {
  const LinkCard({
    required this.link,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onArchive,
    super.key,
  });

  final Link link;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(link.normalizedUrl);
    final domain = uri?.host.replaceFirst('www.', '') ?? link.url;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Preview(link: link),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            link.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (link.isReadLater) Icon(Icons.schedule, size: 18, color: colorScheme.primary),
                        if (link.isFavorite) Icon(Icons.star, size: 18, color: colorScheme.tertiary),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') return onEdit();
                            if (value == 'archive') return onArchive();
                            onDelete();
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'archive', child: Text('Archive')),
                            PopupMenuItem(value: 'delete', child: Text('Move to trash')),
                          ],
                        ),
                      ],
                    ),
                    Text(domain, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: colorScheme.primary)),
                    if ((link.description ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        link.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                    if (link.userNote.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        link.userNote,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.link});

  final Link link;

  @override
  Widget build(BuildContext context) {
    final image = link.imageUrl;
    final favicon = link.faviconUrl;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: image == null || image.isEmpty
          ? Center(
              child: favicon == null || favicon.isEmpty
                  ? const Icon(Icons.link)
                  : Image.network(favicon, width: 28, height: 28, errorBuilder: (_, _, _) => const Icon(Icons.link)),
            )
          : Image.network(image, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.link)),
    );
  }
}
