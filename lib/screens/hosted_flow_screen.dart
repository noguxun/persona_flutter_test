import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../webview/hosted_flow.dart';

/// Runs the hosted flow and pops with a [HostedFlowResult].
class HostedFlowScreen extends StatefulWidget {
  const HostedFlowScreen({super.key, required this.url});

  final Uri url;

  @override
  State<HostedFlowScreen> createState() => _HostedFlowScreenState();
}

class _HostedFlowScreenState extends State<HostedFlowScreen> {
  late final WebViewController _controller;
  bool _loaded = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final params = WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const {},
          )
        : const PlatformWebViewControllerCreationParams();
    _controller =
        WebViewController.fromPlatformCreationParams(
            params,
            onPermissionRequest: _onPermissionRequest,
          )
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..addJavaScriptChannel(
            hostedFlowChannel,
            onMessageReceived: _onMessage,
          )
          ..setNavigationDelegate(
            NavigationDelegate(
              onNavigationRequest: _onNavigation,
              onPageStarted: (_) => _listen(),
              onPageFinished: (_) {
                _loaded = true;
                _listen();
              },
              onWebResourceError: (e) {
                // Later errors are left to the page, which can retry.
                if (!_loaded && (e.isForMainFrame ?? false)) {
                  _finish(HostedFlowError(e.description));
                }
              },
            ),
          );
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
      platform.setOnShowFileSelector(_selectFiles);
    }
    _controller.loadRequest(widget.url);
  }

  void _finish(HostedFlowResult result) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(result);
  }

  Future<void> _listen() async {
    try {
      await _controller.runJavaScript(hostedFlowListenerScript);
    } catch (e) {
      debugPrint('Could not listen for inquiry events: $e');
    }
  }

  Future<void> _onMessage(JavaScriptMessage message) async {
    final result = parseHostedFlowMessage(message.message);
    if (result == null) return;
    final current = Uri.tryParse(await _controller.currentUrl() ?? '');
    if (current != null && isPersonaUrl(current)) _finish(result);
  }

  /// A bare callback carries nothing, so give the event message time to arrive.
  Future<void> _onCallback(HostedFlowResult result) async {
    if (result case HostedFlowComplete(inquiryId: null)) {
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    _finish(result);
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    final url = Uri.tryParse(request.url);
    if (url == null) return NavigationDecision.prevent;
    final result = parseHostedFlowRedirect(
      url,
      redirectUrl: widget.url.queryParameters['redirect-uri'],
    );
    if (result != null) {
      _onCallback(result);
      return NavigationDecision.prevent;
    }
    // Third-party steps such as KCB must stay in this WebView to return here.
    if (!request.isMainFrame ||
        url.scheme == 'https' ||
        url.scheme == 'about') {
      return NavigationDecision.navigate;
    }
    _openExternally(url);
    return NavigationDecision.prevent;
  }

  Future<void> _openExternally(Uri url) async {
    if (!const {'https', 'http', 'mailto', 'tel'}.contains(url.scheme)) return;
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open $url: $e');
    }
  }

  /// Camera and microphone only, and only while a Persona page is showing
  /// (the plugin does not expose the requesting origin).
  Future<void> _onPermissionRequest(WebViewPermissionRequest request) async {
    final current = Uri.tryParse(await _controller.currentUrl() ?? '');
    final permissions = <Permission>[];
    for (final type in request.types) {
      if (type == WebViewPermissionResourceType.camera) {
        permissions.add(Permission.camera);
      } else if (type == WebViewPermissionResourceType.microphone) {
        permissions.add(Permission.microphone);
      } else {
        return request.deny();
      }
    }
    if (current == null || !isPersonaUrl(current)) return request.deny();
    // WebKit shows the system prompt itself.
    if (Platform.isAndroid) {
      final statuses = await permissions.request();
      if (!statuses.values.every((s) => s.isGranted)) return request.deny();
    }
    return request.grant();
  }

  /// Android only; WKWebView handles file inputs itself.
  Future<List<String>> _selectFiles(FileSelectorParams params) async {
    try {
      final images =
          params.acceptTypes.isNotEmpty &&
          params.acceptTypes.every((t) => t.startsWith('image/'));
      if (params.isCaptureEnabled && images) {
        // Required because the manifest declares CAMERA.
        if (!(await Permission.camera.request()).isGranted) return [];
        final photo = await ImagePicker().pickImage(source: ImageSource.camera);
        return photo == null ? [] : [Uri.file(photo.path).toString()];
      }
      final type = images ? FileType.image : FileType.any;
      if (params.mode == FileSelectorMode.openMultiple) {
        final files = await FilePicker.pickFiles(type: type);
        return [for (final f in files) f.uri.toString()];
      }
      final file = await FilePicker.pickFile(type: type);
      return file == null ? [] : [file.uri.toString()];
    } catch (e) {
      debugPrint('File selection failed: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<HostedFlowResult>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(const HostedFlowCanceled());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: CloseButton(
            onPressed: () => _finish(const HostedFlowCanceled()),
          ),
          title: const Text('Inquiry'),
        ),
        body: SafeArea(child: WebViewWidget(controller: _controller)),
      ),
    );
  }
}
