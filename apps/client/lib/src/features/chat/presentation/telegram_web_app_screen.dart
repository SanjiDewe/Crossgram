import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart' as mobile;
import 'package:webview_flutter_windows/webview_flutter_windows.dart'
    as windows;

final class TelegramWebAppPolicy {
  const TelegramWebAppPolicy._();

  static bool allows(Uri origin, Uri candidate) {
    if (candidate.scheme != 'https' || candidate.host.isEmpty) return false;
    return candidate.host == origin.host &&
        (candidate.port == origin.port || candidate.port == 443);
  }
}

class TelegramWebAppScreen extends StatefulWidget {
  const TelegramWebAppScreen({super.key, required this.uri});

  final Uri uri;

  @override
  State<TelegramWebAppScreen> createState() => _TelegramWebAppScreenState();
}

final class _TelegramWebAppScreenState extends State<TelegramWebAppScreen> {
  mobile.WebViewController? _mobileController;
  windows.WebviewController? _windowsController;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.uri.scheme != 'https' || widget.uri.host.isEmpty) {
      _error = const FormatException('Web App URL must use HTTPS');
    } else if (Platform.isWindows) {
      unawaited(_initializeWindows());
    } else {
      _initializeMobile();
    }
  }

  void _initializeMobile() {
    final origin = widget.uri;
    final controller = mobile.WebViewController()
      ..setJavaScriptMode(mobile.JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        mobile.NavigationDelegate(
          onNavigationRequest: (request) =>
              TelegramWebAppPolicy.allows(origin, Uri.parse(request.url))
              ? mobile.NavigationDecision.navigate
              : mobile.NavigationDecision.prevent,
        ),
      )
      ..loadRequest(widget.uri);
    if (mounted) setState(() => _mobileController = controller);
  }

  Future<void> _initializeWindows() async {
    try {
      final controller = windows.WebviewController();
      await controller.initialize();
      // webview_flutter_windows does not expose a navigation delegate. Keep
      // the WebView pinned to the Telegram Web App origin when WebView2
      // reports a redirect or a user-triggered navigation.
      final origin = widget.uri;
      controller.url.listen((url) {
        final candidate = Uri.tryParse(url);
        if (candidate == null ||
            !TelegramWebAppPolicy.allows(origin, candidate)) {
          unawaited(controller.loadUrl(origin.toString()));
        }
      });
      await controller.loadUrl(widget.uri.toString());
      if (mounted) setState(() => _windowsController = controller);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    final controller = _windowsController;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final Widget content;
    if (error != null) {
      content = Center(child: Text('Web App unavailable: $error'));
    } else if (Platform.isWindows) {
      final controller = _windowsController;
      content = controller == null
          ? const Center(child: CircularProgressIndicator())
          : windows.Webview(controller);
    } else {
      final controller = _mobileController;
      content = controller == null
          ? const Center(child: CircularProgressIndicator())
          : mobile.WebViewWidget(controller: controller);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Telegram Web App'),
        actions: [
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: content,
    );
  }
}
