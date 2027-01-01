import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/ssh_session_manager.dart';
import '../services/storage_service.dart';
import 'hosts_screen.dart';
import 'settings_screen.dart';
import 'sftp_screen.dart';
import 'terminal_workspace_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _autoConnectDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryAutoConnect());
  }

  Future<void> _tryAutoConnect() async {
    if (_autoConnectDone || !mounted) return;
    _autoConnectDone = true;
    final appState = context.read<AppStateProvider>();
    final lastId = appState.lastActiveProfileId;
    if (lastId == null || lastId.isEmpty) return;
    final matches = appState.profiles.where((p) => p.id == lastId);
    if (matches.isEmpty) return;
    final sessionManager = context.read<SshSessionManager>();
    if (sessionManager.sessions.isNotEmpty) return;
    await sessionManager.openSession(matches.first, appState);
    if (mounted) setState(() => _index = 1);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final settings = appState.settings;

    if (settings.fullScreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }

    if (settings.landscapeMode) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }

    final screens = [
      HostsScreen(onConnected: () => setState(() => _index = 1)),
      TerminalWorkspaceScreen(
        onOpenHosts: () => setState(() => _index = 0),
        onToggleFullScreen: () => appState.updateSettings(
          settings.copyWith(fullScreen: !settings.fullScreen),
        ),
      ),
      SftpScreen(onOpenHosts: () => setState(() => _index = 0)),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: (settings.fullScreen && _index == 1)
          ? null
          : NavigationBar(
              height: 58,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              backgroundColor: const Color(0xFF161B22),
              indicatorColor: const Color(0xFF1F3A5F),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dns_outlined),
                  selectedIcon: Icon(Icons.dns),
                  label: 'Hosts',
                ),
                NavigationDestination(
                  icon: Icon(Icons.terminal_outlined),
                  selectedIcon: Icon(Icons.terminal),
                  label: 'Terminal',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder),
                  label: 'SFTP',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }
}
