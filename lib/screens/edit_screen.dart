import 'package:flutter/material.dart';

import '../models/template.dart';
import '../models/template_icons.dart';
import '../widgets/template_avatar.dart';

class EditScreen extends StatefulWidget {
  const EditScreen({super.key, this.initial});

  final InquiryTemplate? initial;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _id;
  late final TextEditingController _name;
  late final TextEditingController _redirect;
  late int _color;
  final _scroll = ScrollController();
  late String _icon;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _id = TextEditingController(text: i?.id ?? '')
      ..addListener(() => setState(() {}));
    _name = TextEditingController(text: i?.name ?? '');
    _redirect = TextEditingController(text: i?.redirectUrl ?? '');
    _color = i?.colorValue ?? templatePalette.first.toARGB32();
    _icon = i?.icon ?? defaultTemplateIcon;
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    _redirect.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      InquiryTemplate(
        id: _id.text.trim(),
        name: _name.text.trim(),
        colorValue: _color,
        environment: widget.initial?.environment ?? TemplateEnv.sandbox,
        icon: _icon,
        webview: widget.initial?.webview ?? false,
        redirectUrl: _redirect.text.trim(),
      ),
    );
  }

  Future<void> _pickIcon() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => GridView.extent(
        maxCrossAxisExtent: 56,
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in templateIcons.entries)
            IconButton(
              tooltip: entry.key.replaceAll('_', ' '),
              isSelected: entry.key == _icon,
              style: entry.key == _icon
                  ? IconButton.styleFrom(
                      backgroundColor: Color(_color),
                      foregroundColor: onColor(Color(_color)),
                    )
                  : null,
              onPressed: () => Navigator.of(context).pop(entry.key),
              icon: Icon(entry.value),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _icon = picked);
  }

  @override
  Widget build(BuildContext context) {
    final type = detectIdType(_id.text);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'Add Template' : 'Edit Template'),
      ),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: FilledButton(onPressed: _save, child: const Text('Save')),
            ),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('nameField'),
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Name is required' : null,
                ),
                TextFormField(
                  key: const Key('idField'),
                  controller: _id,
                  decoration: InputDecoration(
                    labelText: 'Template ID',
                    hintText: 'itmpl_... or itmplv_...',
                    helperText: type == null
                        ? null
                        : type == TemplateIdType.template
                        ? 'Detected: template id'
                        : 'Detected: template version id',
                  ),
                  validator: (v) => detectIdType(v ?? '') == null
                      ? 'Must start with itmpl_ or itmplv_'
                      : null,
                ),
                TextFormField(
                  key: const Key('redirectField'),
                  controller: _redirect,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Redirect URL (optional)',
                    helperText: 'Used by the WebView flow',
                  ),
                  validator: (v) => isValidRedirectUrl(v ?? '') ? null : 'Must be a full URL, such as https://... or myapp://...',
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Color(_color),
                    child: Icon(
                      templateIcons[_icon],
                      color: onColor(Color(_color)),
                    ),
                  ),
                  title: const Text('Icon'),
                  subtitle: const Text('Tap to choose'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickIcon,
                ),
                const SizedBox(height: 8),
                const Text('Color'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in templatePalette)
                      GestureDetector(
                        onTap: () => setState(() => _color = c.toARGB32()),
                        child: CircleAvatar(
                          backgroundColor: c,
                          child: _color == c.toARGB32()
                              ? Icon(Icons.check, color: onColor(c))
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
