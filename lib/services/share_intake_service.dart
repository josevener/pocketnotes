import 'dart:async';

import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'link_metadata_fetcher.dart';

class ShareIntakeService {
  final _controller = StreamController<String>.broadcast();
  StreamSubscription<List<SharedMediaFile>>? _mediaSubscription;
  StreamSubscription<String>? _textSubscription;
  final _fetcher = LinkMetadataFetcher();

  Stream<String> get sharedUrls => _controller.stream;

  Future<void> start() async {
    _mediaSubscription ??= ReceiveSharingIntent.instance.getMediaStream().listen((files) {
      for (final file in files) {
        _emitText(file.path);
        if (file.message != null) _emitText(file.message!);
      }
    });

    final initialMedia = await ReceiveSharingIntent.instance.getInitialMedia();
    for (final file in initialMedia) {
      _emitText(file.path);
      if (file.message != null) _emitText(file.message!);
    }
  }

  void dispose() {
    _textSubscription?.cancel();
    _mediaSubscription?.cancel();
    _controller.close();
  }

  void _emitText(String text) {
    final url = _fetcher.extractFirstUrl(text);
    if (url != null) _controller.add(url);
  }
}
