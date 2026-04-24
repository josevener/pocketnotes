import 'package:flutter_test/flutter_test.dart';
import 'package:pocketnotes/services/link_metadata_fetcher.dart';

void main() {
  test('extracts and normalizes the first URL from shared text', () {
    final fetcher = LinkMetadataFetcher();

    expect(
      fetcher.extractFirstUrl('Read this later: example.com/article'),
      'https://example.com/article',
    );
    expect(
      fetcher.extractFirstUrl('Already has a scheme https://flutter.dev'),
      'https://flutter.dev',
    );
    fetcher.close();
  });
}
