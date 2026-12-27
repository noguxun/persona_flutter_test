import 'package:flutter/material.dart';
import 'package:persona_flutter/persona_flutter.dart';

import '../webview/hosted_flow.dart';
import 'inquiry_runner.dart';

bool isInquiryId(String id) {
  final v = id.trim();
  return v.startsWith('inq_') && v.length > 4;
}

/// Starts an existing inquiry. Nothing here is persisted.
class InquiryIdScreen extends StatefulWidget {
  const InquiryIdScreen({super.key});

  @override
  State<InquiryIdScreen> createState() => _InquiryIdScreenState();
}

class _InquiryIdScreenState extends State<InquiryIdScreen> with InquiryRunner {
  final _id = TextEditingController();
  final _session = TextEditingController();
  bool _webview = false;

  @override
  void dispose() {
    _id.dispose();
    _session.dispose();
    super.dispose();
  }

  Future<void> _start() {
    final id = _id.text.trim();
    final text = _session.text.trim();
    final token = text.isEmpty ? null : text;
    if (_webview) {
      final url = hostedFlowResumeUrl(id, token: token);
      return startWebView(url, inquiryId: id);
    }
    final config = InquiryIdConfiguration(inquiryId: id, sessionToken: token);
    return startNative(config, inquiryId: id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Start from inquiry ID')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            key: const Key('inquiryIdField'),
            controller: _id,
            autocorrect: false,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: const InputDecoration(
              labelText: 'Inquiry ID',
              hintText: 'inq_...',
            ),
            onChanged: (_) => setState(() {}),
            validator: (v) =>
                isInquiryId(v ?? '') ? null : 'Must start with inq_',
          ),
          TextFormField(
            key: const Key('sessionField'),
            controller: _session,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Session token (optional)',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('WebView'),
            value: _webview,
            onChanged: (v) => setState(() => _webview = v),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: isInquiryId(_id.text) ? _start : null,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Inquiry'),
          ),
        ],
      ),
    );
  }
}
