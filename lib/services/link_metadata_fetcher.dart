import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../models/link_metadata.dart';

class LinkMetadataFetcher {
  LinkMetadataFetcher({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static final _urlPattern = RegExp(r'(https?:\/\/[^\s]+|(?:www\.)?[a-z0-9-]+\.[a-z]{2,}[^\s]*)', caseSensitive: false);

  String? extractFirstUrl(String text) {
    final match = _urlPattern.firstMatch(text.trim());
    return match == null ? null : ensureScheme(match.group(0)!);
  }

  void close() => _client.close();

  static String ensureScheme(String value) {
    final trimmed = value.trim();
    return trimmed.startsWith(RegExp('https?://', caseSensitive: false)) ? trimmed : 'https://$trimmed';
  }

  Future<LinkMetadata> fetch(String rawUrl) async {
    try {
      final uri = Uri.parse(ensureScheme(rawUrl));
      final response = await _client.get(uri, headers: const {'user-agent': 'PocketNotes/1.0'}).timeout(const Duration(seconds: 8));
      if (response.statusCode < 200 || response.statusCode >= 400) {
        return const LinkMetadata();
      }

      final document = html_parser.parse(response.body);
      final title = _meta(document, 'property', 'og:title') ?? _meta(document, 'name', 'twitter:title') ?? document.querySelector('title')?.text.trim();
      final description = _meta(document, 'property', 'og:description') ?? _meta(document, 'name', 'description') ?? _meta(document, 'name', 'twitter:description');
      final image = _absolute(uri, _meta(document, 'property', 'og:image') ?? _meta(document, 'name', 'twitter:image'));
      final favicon = _absolute(
        uri,
        document.querySelector('link[rel="icon"]')?.attributes['href'] ??
            document.querySelector('link[rel="shortcut icon"]')?.attributes['href'] ??
            '/favicon.ico',
      );

      return LinkMetadata(
        title: _clean(title),
        description: _clean(description),
        imageUrl: image,
        faviconUrl: favicon,
      );
    } catch (_) {
      return const LinkMetadata();
    }
  }

  String? _meta(dynamic document, String key, String value) {
    return document.querySelector('meta[$key="$value"]')?.attributes['content'];
  }

  String? _absolute(Uri base, String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return base.resolve(value.trim()).toString();
  }

  String? _clean(String? value) {
    final text = value?.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text == null || text.isEmpty ? null : text;
  }
}
