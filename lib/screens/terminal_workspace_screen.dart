import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ssh_session_manager.dart';
import '../services/storage_service.dart';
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
                const Icon(Icons.terminal, size: 56, color: Color(0xFF58A6FF)),
                const SizedBox(height: 16),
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
                const SizedBox(height: 20),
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
            _buildTabBar(context, sessionManager, appState),
            Expanded(
              child: TerminalViewPane(
                key: ValueKey(active.id),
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
  ) {
    final sessions = manager.sessions;
    return Container(
      height: 38,
      decoration: const BoxDecoration(
        color: Color(0xFF161B22),
        border: Border(bottom: BorderSide(color: Color(0xFF30363D), width: 1)),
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
                  onTap: () => manager.setActiveIndex(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF0D1117)
                          : Colors.transparent,
                      border: Border(
                        right: const BorderSide(color: Color(0xFF21262D)),
                        top: BorderSide(
                          color: isActive
                              ? const Color(0xFF58A6FF)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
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
                            size: 14,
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
            tooltip: 'New tab',
            icon: const Icon(Icons.add, size: 18),
            onPressed: onOpenHosts,
          ),
          if (manager.activeSession != null &&
              (manager.activeSession!.status == SessionStatus.disconnected ||
                  manager.activeSession!.status == SessionStatus.error))
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Reconnect',
              icon: const Icon(Icons.refresh, size: 18),
              onPressed: () =>
                  manager.reconnectSession(manager.activeSession!.id, appState),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Fullscreen',
            icon: Icon(
              appState.settings.fullScreen
                  ? Icons.fullscreen_exit
                  : Icons.fullscreen,
              size: 18,
            ),
            onPressed: onToggleFullScreen,
          ),
        ],
      ),
    );
  }
}
