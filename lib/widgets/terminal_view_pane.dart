import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import '../models/terminal_settings.dart';
import '../services/ssh_session_manager.dart';

class TerminalViewPane extends StatelessWidget {
  final SshTabSession session;
  final TerminalSettings settings;

  const TerminalViewPane({
    super.key,
    required this.session,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final theme = settings.resolveTerminalTheme();
    return Container(
      color: theme.background,
      padding: EdgeInsets.symmetric(
        horizontal: settings.paddingHorizontal,
        vertical: settings.paddingVertical,
      ),
      child: TerminalView(
        session.terminal,
        controller: session.controller,
        theme: theme,
        autofocus: true,
        backgroundOpacity: 1.0,
        textStyle: TerminalStyle(
          fontSize: settings.fontSize,
          height: settings.lineHeight,
          fontFamily: settings.fontFamily,
        ),
        cursorType: settings.xtermCursorType,
        keyboardType: TextInputType.text,
      ),
    );
  }
}
