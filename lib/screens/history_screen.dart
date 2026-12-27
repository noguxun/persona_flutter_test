import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/history_entry.dart';
import '../storage/history_store.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _store = HistoryStore();
  List<HistoryEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _store.load().then((e) {
      if (mounted) setState(() => _entries = e);
    });
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.clear();
    if (mounted) setState(() => _entries = []);
  }

  Future<void> _copy(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Inquiry ID copied')));
  }

  String _time(DateTime time) {
    final t = time.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)} UTC';
  }

  Widget _tile(HistoryEntry e) {
    final id = e.inquiryId;
    final template = e.templateId == null
        ? 'No template'
        : '${e.templateName} (${e.templateId})';
    final mode = e.mode == InquiryMode.webview ? 'WebView' : 'Native';
    final status = e.status == null
        ? e.outcome.name
        : '${e.outcome.name}: ${e.status}';
    return ListTile(
      title: Text(
        id ?? 'no inquiry id',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      subtitle: Text('$status\n$template\n${_time(e.time)} · $mode'),
      isThreeLine: true,
      onTap: id == null ? null : () => _copy(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            onPressed: entries == null || entries.isEmpty ? null : _clear,
            icon: const Icon(Icons.delete_sweep),
          ),
        ],
      ),
      body: entries == null
          ? const Center(child: CircularProgressIndicator())
          : entries.isEmpty
          ? const Center(child: Text('No inquiries yet.'))
          : ListView.separated(
              itemCount: entries.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) => _tile(entries[i]),
            ),
    );
  }
}
