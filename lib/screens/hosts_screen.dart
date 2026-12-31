import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/ssh_profile.dart';
import '../services/ssh_session_manager.dart';
import '../services/storage_service.dart';
import 'host_editor_screen.dart';

class HostsScreen extends StatefulWidget {
  final VoidCallback onConnected;

  const HostsScreen({super.key, required this.onConnected});

  @override
  State<HostsScreen> createState() => _HostsScreenState();
}

class _HostsScreenState extends State<HostsScreen> {
  final _quickHostCtrl = TextEditingController();
  int _tab = 0;

  @override
  void dispose() {
    _quickHostCtrl.dispose();
    super.dispose();
  }

  Future<void> _connectProfile(SshProfile profile) async {
    final appState = context.read<AppStateProvider>();
    final sessionManager = context.read<SshSessionManager>();
    await sessionManager.openSession(profile, appState);
    widget.onConnected();
  }

  Future<void> _quickConnect() async {
    final input = _quickHostCtrl.text.trim();
    if (input.isEmpty) return;

    var user = 'root';
    var hostPort = input;
    if (input.contains('@')) {
      final parts = input.split('@');
      user = parts.first.trim();
      hostPort = parts.last.trim();
    }
    var host = hostPort;
    var port = 22;
    if (hostPort.contains(':')) {
      final parts = hostPort.split(':');
      host = parts.first.trim();
      port = int.tryParse(parts.last.trim()) ?? 22;
    }

    final pwCtrl = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Connect to $user@$host:$port'),
        content: TextField(
          controller: pwCtrl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, pwCtrl.text),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    if (password == null || !mounted) return;

    final profile = SshProfile(
      id: 'quick_${DateTime.now().millisecondsSinceEpoch}',
      name: '$user@$host',
      host: host,
      port: port,
      username: user,
      authType: AuthType.password,
      createdAt: DateTime.now(),
    );
    final appState = context.read<AppStateProvider>();
    final sessionManager = context.read<SshSessionManager>();
    await sessionManager.openSession(
      profile,
      appState,
      passwordOverride: password,
    );
    _quickHostCtrl.clear();
    widget.onConnected();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terminal'),
        actions: [
          if (_tab == 1 && appState.history.isNotEmpty)
            IconButton(
              tooltip: 'Clear history',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: appState.clearHistory,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const HostEditorScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New Host'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _quickHostCtrl,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Quick connect: user@host:port',
                      prefixIcon: Icon(Icons.bolt, size: 18),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _quickConnect(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _quickConnect,
                  child: const Text('Go'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text('Hosts (${appState.profiles.length})'),
                  icon: const Icon(Icons.dns_outlined, size: 16),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('History (${appState.history.length})'),
                  icon: const Icon(Icons.history, size: 16),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _tab == 0
                ? _buildHostsList(appState)
                : _buildHistoryList(appState),
          ),
        ],
      ),
    );
  }

  Widget _buildHostsList(AppStateProvider appState) {
    final profiles = appState.profiles;
    if (profiles.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.terminal, size: 48, color: Color(0xFF58A6FF)),
              SizedBox(height: 12),
              Text(
                'No saved SSH hosts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 6),
              Text(
                'Tap "New Host" to add a server profile with password or private key authentication.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8B949E)),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 84),
      itemCount: profiles.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Color(0xFF21262D)),
      itemBuilder: (_, i) {
        final p = profiles[i];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFF1F2937),
            child: Icon(
              p.authType == AuthType.privateKey
                  ? Icons.vpn_key_outlined
                  : Icons.terminal_outlined,
              color: const Color(0xFF58A6FF),
              size: 18,
            ),
          ),
          title: Text(
            p.displayLabel,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            p.addressLabel,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Color(0xFF8B949E),
            ),
          ),
          onTap: () => _connectProfile(p),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'connect') {
                await _connectProfile(p);
              } else if (v == 'edit') {
                if (!mounted) return;
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => HostEditorScreen(existing: p),
                  ),
                );
              } else if (v == 'delete') {
                await appState.deleteProfile(p.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'connect', child: Text('Connect')),
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryList(AppStateProvider appState) {
    final history = appState.history;
    if (history.isEmpty) {
      return const Center(
        child: Text(
          'No connection history yet.',
          style: TextStyle(color: Color(0xFF8B949E)),
        ),
      );
    }

    final fmt = DateFormat('MMM d, HH:mm');
    return ListView.separated(
      itemCount: history.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Color(0xFF21262D)),
      itemBuilder: (_, i) {
        final h = history[i];
        return ListTile(
          dense: true,
          leading: Icon(
            h.success ? Icons.check_circle_outline : Icons.error_outline,
            color: h.success
                ? const Color(0xFF3FB950)
                : const Color(0xFFFF7B72),
            size: 18,
          ),
          title: Text(h.label),
          subtitle: Text(
            '${h.address} • ${fmt.format(h.connectedAt)}',
            style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
          ),
        );
      },
    );
  }
}
