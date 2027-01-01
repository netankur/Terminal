import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../services/ssh_session_manager.dart';
import '../services/storage_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/pc_keyboard_toolbar.dart';
import '../widgets/terminal_view_pane.dart';

class TerminalWorkspaceScreen extends StatelessWidget {
  final VoidCallback onOpenHosts;
  final VoidCallback onToggleFullScreen;

  const TerminalWorkspaceScreen({
    super.key,
    required this.onOpenHosts,
    required this.onToggleFullScreen,
  });

  Future<void> _copySelection(
    BuildContext context,
    SshTabSession session,
  ) async {
    final selection = session.controller.selection;
    if (selection == null) {
      AppToast.info(context, 'Long-press terminal text to select, then tap Copy.');
      return;
    }
    final text = session.terminal.buffer.getText(selection);
    if (text.isEmpty) {
      AppToast.info(context, 'No text selected.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      AppToast.success(context, 'Copied ${text.length} characters');
    }
  }

  Future<void> _pasteClipboard(
    BuildContext context,
    SshTabSession session,
  ) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.isNotEmpty) {
      session.writeString(text);
    } else if (context.mounted) {
      AppToast.info(context, 'Clipboard is empty.');
    }
  }

  Future<void> _saveLog(BuildContext context, SshTabSession session) async {
    try {
      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/terminal_${session.profile.displayLabel}_$ts.log');
      final buffer = session.terminal.buffer;
      final sb = StringBuffer();
      for (var i = 0; i < buffer.lines.length; i++) {
        sb.writeln(buffer.lines[i].getText());
      }
      await file.writeAsString(sb.toString());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Log saved: ${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save log: $e')),
        );
      }
    }
  }

  void _showSnippetsSheet(
    BuildContext context,
    SshTabSession session,
    AppStateProvider appState,
  ) {
    final snippets = appState.snippets;
    showModalBottomSheet<void>(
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
                'Quick Snippets',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (snippets.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No snippets yet. Add them in Settings → Snippets.',
                    style: TextStyle(color: Color(0xFF8B949E)),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: snippets.length,
                    itemBuilder: (_, i) {
                      final sn = snippets[i];
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: const Icon(
                          Icons.bolt_rounded,
                          color: Color(0xFF58A6FF),
                          size: 18,
                        ),
                        title: Text(sn.title),
                        subtitle: Text(
                          sn.command,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Color(0xFF8B949E),
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          session.writeString(
                            sn.autoExecute ? '${sn.command}\n' : sn.command,
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionManager = context.watch<SshSessionManager>();
    final appState = context.watch<AppStateProvider>();
    final settings = appState.settings;
    final sessions = sessionManager.sessions;
    final active = sessionManager.activeSession;

    if (sessions.isEmpty || active == null) {
      return Scaffold(
        backgroundColor: settings.resolveTerminalTheme().background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.terminal, size: 52, color: Color(0xFF58A6FF)),
                const SizedBox(height: 14),
                const Text(
                  'Terminal',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'by NetAnkur',
                  style: TextStyle(color: Color(0xFF8B949E), fontSize: 12),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: onOpenHosts,
                  icon: const Icon(Icons.add),
                  label: const Text('Open SSH Session'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: settings.resolveTerminalTheme().background,
      body: SafeArea(
        bottom: !settings.fullScreen,
        child: Column(
          children: [
            _buildTabBar(context, sessionManager, appState, active),
            Expanded(
              child: TerminalViewPane(
                key: ValueKey('${active.id}_${settings.lineWrap}'),
                session: active,
                settings: settings,
              ),
            ),
            if (settings.showKeyboardToolbar)
              PcKeyboardToolbar(
                session: active,
                layout: settings.keyboardLayout,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(
    BuildContext context,
    SshSessionManager manager,
    AppStateProvider appState,
    SshTabSession active,
  ) {
    final sessions = manager.sessions;
    final settings = appState.settings;
    return Container(
      height: 40,
      decoration: const BoxDecoration(
        color: Color(0xFF161B22),
        border: Border(bottom: BorderSide(color: Color(0xFF21262D), width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sessions.length,
              itemBuilder: (_, i) {
                final s = sessions[i];
                final isActive = i == manager.activeIndex;
                final dotColor = switch (s.status) {
                  SessionStatus.connected => const Color(0xFF3FB950),
                  SessionStatus.connecting => const Color(0xFFD29922),
                  SessionStatus.error => const Color(0xFFFF7B72),
                  SessionStatus.disconnected => const Color(0xFF8B949E),
                };
                return InkWell(
                  onTap: () {
                    if (settings.hapticFeedback) HapticFeedback.selectionClick();
                    manager.setActiveIndex(i);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF0D1117)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isActive
                            ? const Color(0xFF30363D)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          s.profile.displayLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontFamily: 'monospace',
                            color: isActive
                                ? const Color(0xFFE6EDF3)
                                : const Color(0xFF8B949E),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => manager.closeSession(s.id),
                          child: const Icon(
                            Icons.close,
                            size: 13,
                            color: Color(0xFF8B949E),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: settings.lineWrap
                ? 'Line wrap ON (tap for horizontal scroll)'
                : 'Line wrap OFF (horizontal scroll active)',
            icon: Icon(
              settings.lineWrap ? Icons.wrap_text : Icons.swap_horiz,
              size: 18,
              color: settings.lineWrap
                  ? const Color(0xFF8B949E)
                  : const Color(0xFF58A6FF),
            ),
            onPressed: () => appState.updateSettings(
              settings.copyWith(lineWrap: !settings.lineWrap),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Snippets',
            icon: const Icon(Icons.bolt_rounded, size: 18),
            onPressed: () => _showSnippetsSheet(context, active, appState),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18),
            padding: EdgeInsets.zero,
            onSelected: (v) {
              switch (v) {
                case 'new':
                  onOpenHosts();
                  break;
                case 'copy':
                  _copySelection(context, active);
                  break;
                case 'paste':
                  _pasteClipboard(context, active);
                  break;
                case 'log':
                  _saveLog(context, active);
                  break;
                case 'reconnect':
                  manager.reconnectSession(active.id, appState);
                  break;
                case 'fullscreen':
                  onToggleFullScreen();
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'new', child: Text('New SSH Tab')),
              const PopupMenuItem(value: 'copy', child: Text('Copy Selection')),
              const PopupMenuItem(value: 'paste', child: Text('Paste')),
              const PopupMenuItem(value: 'log', child: Text('Save Session Log')),
              const PopupMenuItem(value: 'reconnect', child: Text('Reconnect')),
              PopupMenuItem(
                value: 'fullscreen',
                child: Text(
                  settings.fullScreen ? 'Exit Fullscreen' : 'Fullscreen',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
