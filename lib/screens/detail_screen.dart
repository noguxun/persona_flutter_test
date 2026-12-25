import 'dart:async';

import 'package:flutter/material.dart';
import 'package:persona_flutter/persona_flutter.dart';

import '../models/template.dart';
import '../widgets/template_avatar.dart';
import 'edit_screen.dart';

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

class _DetailScreenState extends State<DetailScreen> {
  late InquiryTemplate _t;
  final _subs = <StreamSubscription<dynamic>>[];
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _t = widget.template;
    _subs.add(
      PersonaInquiry.onComplete.listen(
        (e) => _finish('Inquiry complete: ${e.status} (${e.inquiryId})'),
      ),
    );
    _subs.add(
      PersonaInquiry.onCanceled.listen(
        (e) => _finish('Inquiry canceled (${e.inquiryId ?? "no id"})'),
      ),
    );
    _subs.add(
      PersonaInquiry.onError.listen((e) {
        _disposeInquiry();
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Inquiry error: ${e.error}')));
      }),
    );
  }

  void _disposeInquiry() {
    if (_started) {
      _started = false;
      PersonaInquiry.dispose();
    }
  }

  void _finish(String message) {
    _disposeInquiry();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _disposeInquiry();
    super.dispose();
  }

  InquiryConfiguration _config() {
    final env = _t.environment == TemplateEnv.production
        ? InquiryEnvironment.production
        : InquiryEnvironment.sandbox;
    return _t.idType == TemplateIdType.templateVersion
        ? TemplateVersionConfiguration(templateVersion: _t.id, environment: env)
        : TemplateIdConfiguration(templateId: _t.id, environment: env);
  }

  Future<void> _start() async {
    _disposeInquiry();
    await PersonaInquiry.init(configuration: _config());
    _started = true;
    await PersonaInquiry.start();
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<InquiryTemplate>(
      MaterialPageRoute(builder: (_) => EditScreen(initial: _t)),
    );
    if (updated == null) return;
    await widget.onUpdate(updated);
    if (mounted) setState(() => _t = updated);
  }

  Future<void> _setSandbox(bool sandbox) async {
    final updated = InquiryTemplate(
      id: _t.id,
      name: _t.name,
      colorValue: _t.colorValue,
      environment: sandbox ? TemplateEnv.sandbox : TemplateEnv.production,
      icon: _t.icon,
    );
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
