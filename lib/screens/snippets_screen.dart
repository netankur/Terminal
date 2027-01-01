import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/extra_models.dart';
import '../services/storage_service.dart';
import '../widgets/app_toast.dart';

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
      if (context.mounted) AppToast.success(context, 'Snippet saved');
    }
  }

  Future<void> _bulkImportJson(BuildContext context) async {
    final ctrl = TextEditingController();
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulk Import Snippets (JSON)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste a JSON array of {"title","command"} objects or upload a .json file.',
              style: TextStyle(fontSize: 12, color: Color(0xFF8B949E)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              maxLines: 6,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              decoration: const InputDecoration(
                hintText: '[{"title":"Status","command":"systemctl status"}]',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'file'),
            child: const Text('Upload .json'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;
    String raw = action;
    if (action == 'file') {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) return;
      final f = files.single;
      if (f.path != null && f.path!.isNotEmpty) {
        raw = await File(f.path!).readAsString();
      } else {
        raw = utf8.decode(await f.readAsBytes(), allowMalformed: true);
      }
    }
    if (raw.isEmpty || !context.mounted) return;

    try {
      final count = await context.read<AppStateProvider>().addSnippetsBulk(raw);
      if (context.mounted) {
        AppToast.success(context, 'Imported $count snippets');
      }
    } catch (e) {
      if (context.mounted) AppToast.error(context, 'Invalid JSON: $e');
    }
  }

  Future<void> _exportJson(BuildContext context, AppStateProvider appState) async {
    await Clipboard.setData(ClipboardData(text: appState.exportSnippetsJson()));
    if (context.mounted) {
      AppToast.success(context, 'Snippets JSON copied to clipboard');
    }
  }

  Future<void> _confirmDeleteAll(BuildContext context, AppStateProvider appState) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Snippets?'),
        content: Text('Remove all ${appState.snippets.length} saved snippets?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDA3633)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await appState.clearAllSnippets();
      if (context.mounted) AppToast.success(context, 'All snippets deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final snippets = appState.snippets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Snippets'),
        actions: [
          IconButton(
            tooltip: 'Bulk Import JSON',
            icon: const Icon(Icons.file_upload_outlined, size: 20),
            onPressed: () => _bulkImportJson(context),
          ),
          IconButton(
            tooltip: 'Export JSON',
            icon: const Icon(Icons.file_download_outlined, size: 20),
            onPressed: snippets.isEmpty ? null : () => _exportJson(context, appState),
          ),
          IconButton(
            tooltip: 'Delete All',
            icon: const Icon(Icons.delete_sweep_outlined, size: 20),
            onPressed: snippets.isEmpty ? null : () => _confirmDeleteAll(context, appState),
          ),
        ],
      ),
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
