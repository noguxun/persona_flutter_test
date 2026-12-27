import 'package:flutter/material.dart';

import '../models/template.dart';
import '../storage/template_store.dart';
import '../widgets/template_avatar.dart';
import 'detail_screen.dart';
import 'edit_screen.dart';
import 'history_screen.dart';
import 'inquiry_id_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final TemplateStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<InquiryTemplate> _templates = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.store.load().then((t) {
      if (!mounted) return;
      setState(() {
        _templates = t;
        _loading = false;
      });
    });
  }

  Future<void> _persist() => widget.store.save(_templates);

  Future<void> _add() async {
    final t = await Navigator.of(context).push<InquiryTemplate>(
      MaterialPageRoute(builder: (_) => const EditScreen()),
    );
    if (t == null) return;
    setState(() => _templates = [..._templates, t]);
    await _persist();
  }

  void _startFromInquiryId() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const InquiryIdScreen()));
  }

  void _showHistory() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
  }

  Future<void> _delete(InquiryTemplate t) async {
    setState(() => _templates = _templates.where((x) => x != t).toList());
    await _persist();
  }

  Future<void> _open(InquiryTemplate t) async {
    var current = t;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          template: t,
          onUpdate: (updated) async {
            final old = current;
            setState(
              () => _templates = _templates
                  .map((x) => identical(x, old) ? updated : x)
                  .toList(),
            );
            current = updated;
            await _persist();
          },
          onDelete: () => _delete(current),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inquiry Templates'),
        actions: [
          PopupMenuButton<VoidCallback>(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _startFromInquiryId,
                child: const Text('Start from inquiry ID'),
              ),
              PopupMenuItem(value: _add, child: const Text('Add template ID')),
              PopupMenuItem(value: _showHistory, child: const Text('History')),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _templates.isEmpty
          ? const Center(
              child: Text('No templates yet. Use the menu to add one.'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemCount: _templates.length,
              itemBuilder: (context, i) {
                final t = _templates[i];
                return Dismissible(
                  key: ObjectKey(t),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => _delete(t),
                  child: Card.outlined(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                      horizontalTitleGap: 16,
                      leading: TemplateAvatar(template: t, radius: 22),
                      title: Text(
                        t.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            t.id,
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(t),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
