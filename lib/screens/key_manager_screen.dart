import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/extra_models.dart';
import '../services/ssh_key_generator.dart';
import '../services/storage_service.dart';

class KeyManagerScreen extends StatelessWidget {
  const KeyManagerScreen({super.key});

  Future<void> _generateNewKey(BuildContext context) async {
    final nameCtrl = TextEditingController(text: 'Ed25519 Key');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate Ed25519 Key'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Key Name / Label'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('Generate'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !context.mounted) return;

    final pair = SshKeyGenerator.generateEd25519(comment: name.replaceAll(' ', '-'));
    final stored = StoredSshKey(
      id: const Uuid().v4(),
      name: name,
      publicKey: pair.publicKeyOpenSsh,
      createdAt: DateTime.now(),
    );
    await context.read<AppStateProvider>().saveStoredKey(stored, pair.privateKeyPem);
    if (context.mounted) {
      await Clipboard.setData(ClipboardData(text: pair.publicKeyOpenSsh));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Key saved & public key copied!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final keys = appState.storedKeys;

    return Scaffold(
      appBar: AppBar(title: const Text('SSH Keys')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _generateNewKey(context),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Generate Key'),
      ),
      body: keys.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No stored keys yet.\nTap "Generate Key" to create a reusable Ed25519 key pair.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF8B949E)),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 84),
              itemCount: keys.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: Color(0xFF21262D)),
              itemBuilder: (_, i) {
                final k = keys[i];
                return ListTile(
                  leading: const Icon(Icons.vpn_key_outlined, color: Color(0xFF58A6FF)),
                  title: Text(k.name),
                  subtitle: Text(
                    k.publicKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Copy public key',
                        icon: const Icon(Icons.copy, size: 18),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: k.publicKey));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Public key copied')),
                            );
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete key',
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => appState.deleteStoredKey(k.id),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
