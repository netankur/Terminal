import 'package:flutter/material.dart';
import '../models/terminal_settings.dart';
import '../services/ssh_session_manager.dart';

class PcKeyboardToolbar extends StatefulWidget {
  final SshTabSession session;
  final KeyboardToolbarLayout layout;

  const PcKeyboardToolbar({
    super.key,
    required this.session,
    required this.layout,
  });

  @override
  State<PcKeyboardToolbar> createState() => _PcKeyboardToolbarState();
}

class _PcKeyboardToolbarState extends State<PcKeyboardToolbar> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.layout == KeyboardToolbarLayout.expanded;
  }

  @override
  void didUpdateWidget(covariant PcKeyboardToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) {
      _expanded = widget.layout == KeyboardToolbarLayout.expanded;
    }
  }

  void _sendSeq(String seq) {
    widget.session.writeString(seq);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final bg = const Color(0xFF161B22);
    final border = const Color(0xFF30363D);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: border, width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (s.fnActive) _buildFnRow(),
          if (s.ctrlActive) _buildCtrlShortcutsRow(),
          if (_expanded && widget.layout != KeyboardToolbarLayout.compact)
            _buildNavigationRow(),
          _buildPrimaryRow(),
        ],
      ),
    );
  }

  Widget _buildPrimaryRow() {
    final s = widget.session;
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        children: [
          _key('ESC', () => _sendSeq('\x1B')),
          _modKey('CTRL', s.ctrlActive, s.toggleCtrl),
          _modKey('ALT', s.altActive, s.toggleAlt),
          _key('TAB', () => _sendSeq('\t')),
          _modKey('SHIFT', s.shiftActive, s.toggleShift),
          _modKey('FN', s.fnActive, s.toggleFn),
          _divider(),
          _key('←', () => _sendSeq('\x1B[D'), width: 34),
          _key('↓', () => _sendSeq('\x1B[B'), width: 34),
          _key('↑', () => _sendSeq('\x1B[A'), width: 34),
          _key('→', () => _sendSeq('\x1B[C'), width: 34),
          if (widget.layout != KeyboardToolbarLayout.compact) ...[
            _divider(),
            _iconKey(
              _expanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
              () => setState(() => _expanded = !_expanded),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNavigationRow() {
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        children: [
          _key('HOME', () => _sendSeq('\x1B[H')),
          _key('END', () => _sendSeq('\x1B[F')),
          _key('INS', () => _sendSeq('\x1B[2~')),
          _key('DEL', () => _sendSeq('\x1B[3~')),
          _key('PGUP', () => _sendSeq('\x1B[5~')),
          _key('PGDN', () => _sendSeq('\x1B[6~')),
          _divider(),
          _key('|', () => _sendSeq('|'), width: 30),
          _key('/', () => _sendSeq('/'), width: 30),
          _key('-', () => _sendSeq('-'), width: 30),
          _key('_', () => _sendSeq('_'), width: 30),
          _key('~', () => _sendSeq('~'), width: 30),
          _key(':', () => _sendSeq(':'), width: 30),
        ],
      ),
    );
  }

  Widget _buildFnRow() {
    const fnSeqs = <String, String>{
      'F1': '\x1BOP',
      'F2': '\x1BOQ',
      'F3': '\x1BOR',
      'F4': '\x1BOS',
      'F5': '\x1B[15~',
      'F6': '\x1B[17~',
      'F7': '\x1B[18~',
      'F8': '\x1B[19~',
      'F9': '\x1B[20~',
      'F10': '\x1B[21~',
      'F11': '\x1B[23~',
      'F12': '\x1B[24~',
    };
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        children: fnSeqs.entries
            .map((e) => _key(e.key, () => _sendSeq(e.value)))
            .toList(),
      ),
    );
  }

  Widget _buildCtrlShortcutsRow() {
    const shortcuts = ['C', 'D', 'Z', 'L', 'A', 'E', 'R', 'W', 'U', 'K', 'X', 'O'];
    return SizedBox(
      height: 32,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        children: shortcuts
            .map(
              (ch) => _key('^$ch', () => widget.session.writeString(ch),
                  accent: true),
            )
            .toList(),
      ),
    );
  }

  Widget _key(
    String label,
    VoidCallback onTap, {
    double? width,
    bool accent = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: accent ? const Color(0xFF1F3A5F) : const Color(0xFF21262D),
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Container(
            width: width,
            constraints: const BoxConstraints(minWidth: 38),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: accent ? const Color(0xFF79C0FF) : const Color(0xFFE6EDF3),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modKey(String label, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: active ? const Color(0xFF238636) : const Color(0xFF21262D),
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 42),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFFC9D1D9),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconKey(IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: const Color(0xFF21262D),
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            child: Icon(icon, size: 18, color: const Color(0xFF8B949E)),
          ),
        ),
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      color: const Color(0xFF30363D),
    );
  }
}
