import 'package:flutter/material.dart';
import 'package:persona_flutter/persona_flutter.dart';

import '../models/template.dart';
import '../webview/hosted_flow.dart';
import '../widgets/template_avatar.dart';
import 'edit_screen.dart';
import 'inquiry_runner.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.template,
    required this.onUpdate,
    required this.onDelete,
  });

  final InquiryTemplate template;
  final Future<void> Function(InquiryTemplate) onUpdate;
  final Future<void> Function() onDelete;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> with InquiryRunner {
  late InquiryTemplate _t;

  @override
  void initState() {
    super.initState();
    _t = widget.template;
  }

  InquiryConfiguration _config() {
    final env = _t.environment == TemplateEnv.production
        ? InquiryEnvironment.production
        : InquiryEnvironment.sandbox;
    return _t.idType == TemplateIdType.templateVersion
        ? TemplateVersionConfiguration(templateVersion: _t.id, environment: env)
        : TemplateIdConfiguration(templateId: _t.id, environment: env);
  }

  Future<void> _start() => _t.webview
      ? startWebView(hostedFlowUrl(_t), template: _t)
      : startNative(_config(), template: _t);

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<InquiryTemplate>(
      MaterialPageRoute(builder: (_) => EditScreen(initial: _t)),
    );
    if (updated == null) return;
    await widget.onUpdate(updated);
    if (mounted) setState(() => _t = updated);
  }

  Future<void> _setSandbox(bool sandbox) => _update(
    _t.copyWith(
      environment: sandbox ? TemplateEnv.sandbox : TemplateEnv.production,
    ),
  );

  Future<void> _setWebView(bool webview) =>
      _update(_t.copyWith(webview: webview));

  Future<void> _update(InquiryTemplate updated) async {
    setState(() => _t = updated);
    await widget.onUpdate(updated);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete template?'),
        content: Text(_t.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pop();
    await widget.onDelete();
  }

  Widget _row(String label, Widget value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        SizedBox(width: 56, child: Text(label)),
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: value),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t.name),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: _edit,
            icon: const Icon(Icons.edit),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card.outlined(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _row('Icon', TemplateAvatar(template: _t, radius: 18)),
                const Divider(height: 1),
                _row(
                  'ID',
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_t.id, style: const TextStyle(fontSize: 13)),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Sandbox'),
                  value: _t.environment == TemplateEnv.sandbox,
                  onChanged: _setSandbox,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('WebView'),
                  value: _t.webview,
                  onChanged: _setWebView,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Inquiry'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _delete,
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete),
            label: const Text('Delete template'),
          ),
        ],
      ),
    );
  }
}
