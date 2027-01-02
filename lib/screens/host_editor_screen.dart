import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/ssh_profile.dart';
import '../services/ssh_key_generator.dart';
import '../services/storage_service.dart';

class HostEditorScreen extends StatefulWidget {
  final SshProfile? existing;

  const HostEditorScreen({super.key, this.existing});

  @override
  State<HostEditorScreen> createState() => _HostEditorScreenState();
}

class _HostEditorScreenState extends State<HostEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _keyCtrl;
  late final TextEditingController _passphraseCtrl;
  late final TextEditingController _groupCtrl;
  late final TextEditingController _initCmdCtrl;
  late AuthType _authType;
  bool _obscurePw = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _hostCtrl = TextEditingController(text: e?.host ?? '');
    _portCtrl = TextEditingController(text: (e?.port ?? 22).toString());
    _userCtrl = TextEditingController(text: e?.username ?? 'root');
    _passwordCtrl = TextEditingController();
    _keyCtrl = TextEditingController();
    _passphraseCtrl = TextEditingController();
    _groupCtrl = TextEditingController(text: e?.group ?? '');
    _initCmdCtrl = TextEditingController(text: e?.initialCommand ?? '');
    _authType = e?.authType ?? AuthType.password;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _userCtrl.dispose();
    _passwordCtrl.dispose();
    _keyCtrl.dispose();
    _passphraseCtrl.dispose();
    _groupCtrl.dispose();
    _initCmdCtrl.dispose();
    super.dispose();
  }

  Future<void> _importKeyFile() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    final path = files.single.path;
    if (path == null) return;
    final content = await File(path).readAsString();
    setState(() => _keyCtrl.text = content);
  }

  Future<void> _pickSavedKey() async {
    final appState = context.read<AppStateProvider>();
    final keys = appState.storedKeys;
    if (keys.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No saved keys yet. Generate one in SSH Key Manager or tap Generate.'),
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Saved SSH Key',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: keys.length,
                  itemBuilder: (_, i) {
                    final k = keys[i];
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: const Icon(
                        Icons.vpn_key_outlined,
                        color: Color(0xFF58A6FF),
                        size: 18,
                      ),
                      title: Text(k.name),
                      subtitle: Text(
                        k.publicKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Color(0xFF8B949E),
                        ),
                      ),
                      onTap: () => Navigator.pop(ctx, k.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;
    final pem = await appState.getStoredPrivateKey(selected);
    if (!mounted) return;
    if (pem == null || pem.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read private key from secure storage.')),
      );
      return;
    }
    setState(() {
      _keyCtrl.text = pem;
      _passphraseCtrl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved private key loaded.')),
    );
  }

  Future<void> _generateKeyPair() async {
    final label = _userCtrl.text.trim().isNotEmpty
        ? '${_userCtrl.text.trim()}@terminal'
        : 'netankur-terminal';
    final pair = SshKeyGenerator.generateEd25519(comment: label);
    setState(() {
      _keyCtrl.text = pair.privateKeyPem;
      _passphraseCtrl.clear();
    });
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ed25519 Key Generated'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The private key has been filled in below. Copy this public key and add it to your server\'s ~/.ssh/authorized_keys:',
              style: TextStyle(fontSize: 12, color: Color(0xFF8B949E)),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF30363D)),
              ),
              child: SelectableText(
                pair.publicKeyOpenSsh,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: pair.publicKeyOpenSsh),
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Public key copied to clipboard')),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy Public Key'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final appState = context.read<AppStateProvider>();
    final id = widget.existing?.id ?? const Uuid().v4();
    final profile = SshProfile(
      id: id,
      name: _nameCtrl.text.trim(),
      host: _hostCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? 22,
      username: _userCtrl.text.trim(),
      authType: _authType,
      group: _groupCtrl.text.trim().isEmpty ? null : _groupCtrl.text.trim(),
      initialCommand: _initCmdCtrl.text.trim().isEmpty
          ? null
          : _initCmdCtrl.text.trim(),
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      lastConnectedAt: widget.existing?.lastConnectedAt,
    );

    await appState.saveProfile(
      profile,
      password: _passwordCtrl.text.isNotEmpty ? _passwordCtrl.text : null,
      privateKey: _keyCtrl.text.trim().isNotEmpty ? _keyCtrl.text.trim() : null,
      passphrase: _passphraseCtrl.text.isNotEmpty ? _passphraseCtrl.text : null,
    );

    if (mounted) Navigator.pop(context, profile);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'New SSH Host' : 'Edit SSH Host'),
        actions: [
          FilledButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Profile Name (optional)',
                hintText: 'Production Server',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _hostCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Host / IP',
                      hintText: '192.168.1.10',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _portCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Port'),
                    validator: (v) {
                      final p = int.tryParse(v ?? '');
                      if (p == null || p < 1 || p > 65535) return 'Invalid';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _userCtrl,
              decoration: const InputDecoration(labelText: 'Username'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            SegmentedButton<AuthType>(
              segments: const [
                ButtonSegment(
                  value: AuthType.password,
                  label: Text('Password'),
                  icon: Icon(Icons.password),
                ),
                ButtonSegment(
                  value: AuthType.privateKey,
                  label: Text('Private Key'),
                  icon: Icon(Icons.vpn_key_outlined),
                ),
              ],
              selected: {_authType},
              onSelectionChanged: (set) =>
                  setState(() => _authType = set.first),
            ),
            const SizedBox(height: 16),
            if (_authType == AuthType.password)
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscurePw,
                decoration: InputDecoration(
                  labelText: widget.existing == null
                      ? 'Password'
                      : 'New Password (leave empty to keep)',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePw ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePw = !_obscurePw),
                  ),
                ),
              )
            else ...[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text(
                    'Private Key (PEM / OpenSSH)',
                    style: TextStyle(fontSize: 13, color: Color(0xFF8B949E)),
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: _pickSavedKey,
                        icon: const Icon(Icons.vpn_key_outlined, size: 16),
                        label: const Text('Saved'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _generateKeyPair,
                        icon: const Icon(Icons.auto_awesome, size: 16),
                        label: const Text('Generate'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _importKeyFile,
                        icon: const Icon(Icons.file_open, size: 16),
                        label: const Text('Import'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              TextFormField(
                controller: _keyCtrl,
                maxLines: 5,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: InputDecoration(
                  hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                  helperText: widget.existing != null
                      ? 'Leave empty to keep existing stored key.'
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passphraseCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Key Passphrase (optional)',
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _groupCtrl,
              decoration: const InputDecoration(
                labelText: 'Group (optional)',
                hintText: 'Cloud / Homelab',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _initCmdCtrl,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Startup Command (optional)',
                hintText: 'tmux attach || tmux new',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
