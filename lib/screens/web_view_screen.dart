import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/app_database.dart';
import '../data/repositories/links_repository.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({
    required this.link,
    required this.linksRepository,
    super.key,
  });

  final Link link;
  final LinksRepository linksRepository;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  static const _browserChannel = MethodChannel('pocketnotes/browser');

  late final WebViewController _controller;
  var _progress = 0;
  var _title = '';
  var _failed = false;
  String? _errorDescription;
  var _canGoBack = false;
  var _canGoForward = false;

  @override
  void initState() {
    super.initState();
    widget.linksRepository.recordVisit(widget.link.id);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) => setState(() => _progress = progress),
          onPageStarted: (_) => setState(() {
            _failed = false;
            _errorDescription = null;
          }),
          onPageFinished: (_) => _refreshState(),
          onWebResourceError: (error) {
            if (error.isForMainFrame == false) return;
            setState(() {
              _failed = true;
              _errorDescription = error.description;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.link.normalizedUrl));
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.link.normalizedUrl;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_title.isEmpty ? widget.link.title : _title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(url, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Back', onPressed: _canGoBack ? () async => _controller.goBack() : null, icon: const Icon(Icons.arrow_back)),
          IconButton(tooltip: 'Forward', onPressed: _canGoForward ? () async => _controller.goForward() : null, icon: const Icon(Icons.arrow_forward)),
          IconButton(tooltip: 'Refresh', onPressed: () => _controller.reload(), icon: const Icon(Icons.refresh)),
          IconButton(tooltip: 'Share', onPressed: () => Share.share(url), icon: const Icon(Icons.ios_share)),
          PopupMenuButton<_BrowserAction>(
            tooltip: 'Open externally',
            icon: const Icon(Icons.open_in_browser),
            onSelected: _openExternal,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _BrowserAction.brave,
                child: Row(
                  children: [
                    Icon(Icons.shield_outlined),
                    SizedBox(width: 12),
                    Text('Brave'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _BrowserAction.defaultBrowser,
                child: Row(
                  children: [
                    Icon(Icons.public),
                    SizedBox(width: 12),
                    Text('Default browser'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _BrowserAction.chooseBrowser,
                child: Row(
                  children: [
                    Icon(Icons.apps),
                    SizedBox(width: 12),
                    Text('Choose browser'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: _progress < 100 ? LinearProgressIndicator(value: _progress / 100) : const SizedBox(height: 3),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_failed)
            ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off, size: 48),
                      const SizedBox(height: 12),
                      Text('This page could not be loaded.', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        _errorDescription == null || _errorDescription!.isEmpty
                            ? 'The website may block in-app browsers. Try opening it in your browser.'
                            : _errorDescription!,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _openExternal(_BrowserAction.brave),
                        icon: const Icon(Icons.open_in_browser),
                        label: const Text('Open in Brave'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _refreshState() async {
    final title = await _controller.getTitle();
    final back = await _controller.canGoBack();
    final forward = await _controller.canGoForward();
    if (!mounted) return;
    setState(() {
      _title = title ?? '';
      _canGoBack = back;
      _canGoForward = forward;
    });
  }

  Future<void> _openExternal(_BrowserAction action) async {
    switch (action) {
      case _BrowserAction.brave:
        final opened = await _openWithPackage('com.brave.browser');
        if (opened) return;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Brave is not installed. Choose another browser.')),
          );
        }
        await _openChooser();
      case _BrowserAction.defaultBrowser:
        await _openDefaultBrowser();
      case _BrowserAction.chooseBrowser:
        await _openChooser();
    }
  }

  Future<void> _openDefaultBrowser() async {
    final uri = Uri.parse(widget.link.normalizedUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openChooser() async {
    final opened = await _openViaPlatform({'url': widget.link.normalizedUrl, 'chooser': true});
    if (!opened) await _openDefaultBrowser();
  }

  Future<bool> _openWithPackage(String packageName) {
    return _openViaPlatform({'url': widget.link.normalizedUrl, 'packageName': packageName});
  }

  Future<bool> _openViaPlatform(Map<String, Object> arguments) async {
    try {
      return await _browserChannel.invokeMethod<bool>('openUrl', arguments) ?? false;
    } on MissingPluginException {
      await _openDefaultBrowser();
      return true;
    } on PlatformException {
      return false;
    }
  }
}

enum _BrowserAction { brave, defaultBrowser, chooseBrowser }
