import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:xterm/xterm.dart';
import '../models/ssh_profile.dart';
import 'storage_service.dart';

enum SessionStatus { connecting, connected, disconnected, error }

class SshTabSession {
  final String id;
  final SshProfile profile;
  final Terminal terminal;
  final TerminalController controller;
  final String? passwordOverride;
  final String? privateKeyOverride;
  final String? passphraseOverride;

  SessionStatus status = SessionStatus.connecting;
  String? errorMessage;
  SSHClient? client;
  SSHSession? shell;
  StreamSubscription<Uint8List>? _stdoutSub;
  StreamSubscription<Uint8List>? _stderrSub;

  // Modifier states for the PC keyboard toolbar
  bool ctrlActive = false;
  bool altActive = false;
  bool shiftActive = false;
  bool fnActive = false;

  final VoidCallback _onChanged;

  SshTabSession({
    required this.id,
    required this.profile,
    required int scrollbackLines,
    required VoidCallback onChanged,
    this.passwordOverride,
    this.privateKeyOverride,
    this.passphraseOverride,
  })  : _onChanged = onChanged,
        terminal = Terminal(maxLines: scrollbackLines),
        controller = TerminalController();

  void toggleCtrl() {
    ctrlActive = !ctrlActive;
    _onChanged();
  }

  void toggleAlt() {
    altActive = !altActive;
    _onChanged();
  }

  void toggleShift() {
    shiftActive = !shiftActive;
    _onChanged();
  }

  void toggleFn() {
    fnActive = !fnActive;
    _onChanged();
  }

  void clearModifiers() {
    if (ctrlActive || altActive || shiftActive) {
      ctrlActive = false;
      altActive = false;
      shiftActive = false;
      _onChanged();
    }
  }

  void writeBytes(Uint8List data) {
    shell?.write(data);
  }

  void writeString(String text) {
    final s = shell;
    if (s == null) return;
    if (!ctrlActive && !altActive && !shiftActive) {
      s.write(utf8.encode(text));
      return;
    }
    if (ctrlActive && text.length == 1) {
      final code = text.toUpperCase().codeUnitAt(0);
      if (code >= 64 && code <= 95) {
        final ctrlByte = code - 64;
        final payload = altActive ? [0x1B, ctrlByte] : [ctrlByte];
        s.write(Uint8List.fromList(payload));
        clearModifiers();
        return;
      }
    }
    if (altActive) {
      s.write(Uint8List.fromList([0x1B, ...utf8.encode(text)]));
      clearModifiers();
      return;
    }
    s.write(utf8.encode(text));
    if (shiftActive) {
      clearModifiers();
    }
  }

  Future<void> connect(AppStateProvider appState) async {
    status = SessionStatus.connecting;
    errorMessage = null;
    terminal.write('Connecting to ${profile.addressLabel}...\r\n');
    _onChanged();

    try {
      final socket = await SSHSocket.connect(
        profile.host,
        profile.port,
        timeout: const Duration(seconds: 20),
      );

      SSHClient sshClient;
      if (profile.authType == AuthType.privateKey) {
        final pem = privateKeyOverride ??
            await appState.secureStorage.getPrivateKey(profile.id) ??
            '';
        final passphrase = passphraseOverride ??
            await appState.secureStorage.getPassphrase(profile.id);
        if (pem.trim().isEmpty) {
          throw Exception('Private key is missing for this profile.');
        }
        final identities = SSHKeyPair.fromPem(
          pem,
          passphrase?.isNotEmpty == true ? passphrase : null,
        );
        sshClient = SSHClient(
          socket,
          username: profile.username,
          identities: identities,
          keepAliveInterval: const Duration(seconds: 10),
        );
      } else {
        final password = passwordOverride ??
            await appState.secureStorage.getPassword(profile.id) ??
            '';
        sshClient = SSHClient(
          socket,
          username: profile.username,
          onPasswordRequest: () => password,
          keepAliveInterval: const Duration(seconds: 10),
        );
      }

      client = sshClient;
      final s = await sshClient.shell(
        pty: SSHPtyConfig(
          type: 'xterm-256color',
          width: terminal.viewWidth > 0 ? terminal.viewWidth : 80,
          height: terminal.viewHeight > 0 ? terminal.viewHeight : 24,
        ),
      );
      shell = s;

      _stdoutSub = s.stdout.listen(
        (data) => terminal.write(utf8.decode(data, allowMalformed: true)),
        onDone: _handleSessionClosed,
        onError: (e) {
          terminal.write('\r\n[Stream error: $e]\r\n');
          _handleSessionClosed();
        },
      );

      _stderrSub = s.stderr.listen(
        (data) => terminal.write(utf8.decode(data, allowMalformed: true)),
      );

      terminal.onOutput = (output) {
        writeString(output);
      };

      terminal.onResize = (width, height, pixelWidth, pixelHeight) {
        shell?.resizeTerminal(width, height, pixelWidth, pixelHeight);
      };

      status = SessionStatus.connected;
      _manualDisconnect = false;
      _reconnectAttempts = 0;
      _lastAppState = appState;
      await appState.markConnected(profile.id);
      await appState.addHistory(
        ConnectionHistoryEntry(
          id: const Uuid().v4(),
          profileId: profile.id,
          label: profile.displayLabel,
          address: profile.addressLabel,
          connectedAt: DateTime.now(),
          success: true,
        ),
      );

      if (profile.initialCommand != null &&
          profile.initialCommand!.trim().isNotEmpty) {
        shell?.write(utf8.encode('${profile.initialCommand!.trim()}\n'));
      }

      _onChanged();
    } catch (e) {
      status = SessionStatus.error;
      errorMessage = e.toString();
      terminal.write('\r\n[Connection failed: $errorMessage]\r\n');
      await appState.addHistory(
        ConnectionHistoryEntry(
          id: const Uuid().v4(),
          profileId: profile.id,
          label: profile.displayLabel,
          address: profile.addressLabel,
          connectedAt: DateTime.now(),
          success: false,
          errorMessage: errorMessage,
        ),
      );
      _onChanged();
    }
  }

  AppStateProvider? _lastAppState;
  bool _manualDisconnect = false;
  int _reconnectAttempts = 0;

  void _handleSessionClosed() {
    if (status == SessionStatus.disconnected) return;
    final appState = _lastAppState;
    if (!_manualDisconnect &&
        appState != null &&
        appState.settings.autoReconnect &&
        _reconnectAttempts < 3) {
      _reconnectAttempts++;
      final delaySec = _reconnectAttempts * 2;
      status = SessionStatus.connecting;
      terminal.write(
        '\r\n[Connection lost — reconnecting in ${delaySec}s ($_reconnectAttempts/3)...]\r\n',
      );
      _onChanged();
      Future.delayed(Duration(seconds: delaySec), () {
        if (!_manualDisconnect && status == SessionStatus.connecting) {
          connect(appState);
        }
      });
      return;
    }
    status = SessionStatus.disconnected;
    terminal.write('\r\n[Session closed]\r\n');
    _onChanged();
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    await _stdoutSub?.cancel();
    await _stderrSub?.cancel();
    _stdoutSub = null;
    _stderrSub = null;
    shell?.close();
    shell = null;
    client?.close();
    client = null;
    status = SessionStatus.disconnected;
    _onChanged();
  }

  Future<void> dispose() async {
    await disconnect();
  }
}

class SshSessionManager extends ChangeNotifier {
  final List<SshTabSession> _sessions = [];
  int _activeIndex = -1;

  List<SshTabSession> get sessions => List.unmodifiable(_sessions);
  int get activeIndex => _activeIndex;
  SshTabSession? get activeSession =>
      (_activeIndex >= 0 && _activeIndex < _sessions.length)
          ? _sessions[_activeIndex]
          : null;

  void setActiveIndex(int index) {
    if (index >= 0 && index < _sessions.length && index != _activeIndex) {
      _activeIndex = index;
      notifyListeners();
    }
  }

  Future<SshTabSession> openSession(
    SshProfile profile,
    AppStateProvider appState, {
    String? passwordOverride,
    String? privateKeyOverride,
    String? passphraseOverride,
  }) async {
    final session = SshTabSession(
      id: const Uuid().v4(),
      profile: profile,
      scrollbackLines: appState.settings.scrollbackLines,
      onChanged: notifyListeners,
      passwordOverride: passwordOverride,
      privateKeyOverride: privateKeyOverride,
      passphraseOverride: passphraseOverride,
    );
    _sessions.add(session);
    _activeIndex = _sessions.length - 1;
    notifyListeners();

    unawaited(session.connect(appState));
    return session;
  }

  Future<void> closeSession(String sessionId) async {
    final index = _sessions.indexWhere((s) => s.id == sessionId);
    if (index < 0) return;
    final session = _sessions.removeAt(index);
    await session.dispose();
    if (_sessions.isEmpty) {
      _activeIndex = -1;
    } else if (_activeIndex >= _sessions.length) {
      _activeIndex = _sessions.length - 1;
    }
    notifyListeners();
  }

  Future<void> reconnectSession(
    String sessionId,
    AppStateProvider appState,
  ) async {
    final session = _sessions.firstWhere(
      (s) => s.id == sessionId,
      orElse: () => throw StateError('Session not found'),
    );
    await session.disconnect();
    await session.connect(appState);
  }
}
