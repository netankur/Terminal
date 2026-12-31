import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/extra_models.dart';
import '../services/storage_service.dart';

class SnippetsScreen extends StatelessWidget {
  const SnippetsScreen({super.key});

  Future<void> _editSnippet(BuildContext context, [CommandSnippet? existing]) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final cmdCtrl = TextEditingController(text: existing?.command ?? '');
    final groupCtrl = TextEditingController(text: existing?.group ?? '');
    var autoExec = existing?.autoExecute ?? true;

    final saved = await showDialog<CommandSnippet>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'New Snippet' : 'Edit Snippet'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cmdCtrl,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Command'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: groupCtrl,
                  decoration: const InputDecoration(labelText: 'Group (optional)'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-execute (send Enter)'),
                  value: autoExec,
                  onChanged: (v) => setState(() => autoExec = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty || cmdCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(
                  ctx,
                  CommandSnippet(
                    id: existing?.id ?? const Uuid().v4(),
                    title: titleCtrl.text.trim(),
                    command: cmdCtrl.text.trim(),
                    group: groupCtrl.text.trim().isEmpty ? null : groupCtrl.text.trim(),
                    autoExecute: autoExec,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != null && context.mounted) {
      await context.read<AppStateProvider>().saveSnippet(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final snippets = appState.snippets;

    return Scaffold(
      appBar: AppBar(title: const Text('Snippets')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editSnippet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Snippet'),
      ),
      body: snippets.isEmpty
          ? const Center(
              child: Text(
                'No snippets saved yet.',
                style: TextStyle(color: Color(0xFF8B949E)),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 84),
              itemCount: snippets.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: Color(0xFF21262D)),
              itemBuilder: (_, i) {
                final s = snippets[i];
                return ListTile(
                  leading: const Icon(Icons.bolt_rounded, color: Color(0xFF58A6FF)),
                  title: Text(s.title),
                  subtitle: Text(
                    s.command,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: Color(0xFF8B949E),
                    ),
                  ),
                  onTap: () => _editSnippet(context, s),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => appState.deleteSnippet(s.id),
                  ),
                );
              },
            ),
    );
  }
}
