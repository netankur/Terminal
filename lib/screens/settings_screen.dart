import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../models/terminal_settings.dart';
import '../models/terminal_theme_preset.dart';
import '../services/storage_service.dart';
import '../widgets/app_toast.dart';
import 'about_screen.dart';
import 'key_manager_screen.dart';
import 'snippets_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _bgSwatches = <int>[
    0xFF0D1117,
    0xFF000000,
    0xFF1A1B26,
    0xFF282A36,
    0xFF2E3440,
    0xFF002B36,
  ];

  static const _fgSwatches = <int>[
    0xFFE6EDF3,
    0xFF00FF87,
    0xFF58A6FF,
    0xFFF8F8F2,
    0xFFFFD740,
    0xFFFFFFFF,
  ];

  Future<void> _exportBackup(BuildContext context, AppStateProvider appState) async {
    final json = appState.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    try {
      Directory dir;
      try {
        dir = Directory('/storage/emulated/0/Download/Terminal');
        if (!await dir.exists()) await dir.create(recursive: true);
      } catch (_) {
        dir = await getExternalStorageDirectory() ??
            await getApplicationDocumentsDirectory();
      }
      final ts = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/terminal_backup_$ts.json');
      await file.writeAsString(json);
      if (context.mounted) {
        AppToast.success(context, 'Saved .json backup & copied to clipboard');
      }
    } catch (_) {
      if (context.mounted) {
        AppToast.success(context, 'Backup JSON copied to clipboard');
      }
    }
  }

  Future<void> _importBackup(BuildContext context, AppStateProvider appState) async {
    final ctrl = TextEditingController();
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          decoration: const InputDecoration(hintText: 'Paste backup JSON or upload .json'),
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
            child: const Text('Restore'),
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
      await appState.importBackupJson(raw);
      if (context.mounted) {
        AppToast.success(context, 'Backup restored successfully');
      }
    } catch (e) {
      if (context.mounted) {
        AppToast.error(context, 'Invalid backup JSON: $e');
      }
    }
  }

  Widget _card(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: Color(0xFF58A6FF),
              ),
            ),
          ),
          Material(
            color: const Color(0xFF161B22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFF21262D)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFF21262D)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final s = appState.settings;
    Future<void> update(TerminalSettings next) => appState.updateSettings(next);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _card('Tools & Data', [
            ListTile(
              leading: const Icon(Icons.bolt_rounded, color: Color(0xFF58A6FF)),
              title: const Text('Command Snippets'),
              subtitle: Text('${appState.snippets.length} saved commands'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const SnippetsScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.vpn_key_outlined, color: Color(0xFF58A6FF)),
              title: const Text('SSH Key Manager'),
              subtitle: Text('${appState.storedKeys.length} stored Ed25519 keys'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const KeyManagerScreen()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Backup & Restore',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Export or import profiles, snippets & settings',
                    style: TextStyle(fontSize: 12, color: Color(0xFF8B949E)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _exportBackup(context, appState),
                          icon: const Icon(Icons.upload_outlined, size: 16),
                          label: const Text('Export'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _importBackup(context, appState),
                          icon: const Icon(Icons.download_outlined, size: 16),
                          label: const Text('Import'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
          _card('Session & Behavior', [
            SwitchListTile(
              title: const Text('Terminal Line Wrap'),
              subtitle: Text(
                s.lineWrap
                    ? 'Wrap long lines to screen width'
                    : 'OFF: Horizontal scrolling enabled',
              ),
              value: s.lineWrap,
              onChanged: (v) => update(s.copyWith(lineWrap: v)),
            ),
            ListTile(
              title: const Text('Session Stay Duration'),
              subtitle: Text(
                s.sessionStayMinutes == 0
                    ? 'Always keep session open'
                    : 'Auto-close after ${s.sessionStayMinutes} min in background',
              ),
              trailing: DropdownButton<int>(
                value: s.sessionStayMinutes,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Always')),
                  DropdownMenuItem(value: 5, child: Text('5 min')),
                  DropdownMenuItem(value: 15, child: Text('15 min')),
                  DropdownMenuItem(value: 30, child: Text('30 min')),
                  DropdownMenuItem(value: 60, child: Text('1 hour')),
                  DropdownMenuItem(value: 120, child: Text('2 hours')),
                ],
                onChanged: (v) {
                  if (v != null) update(s.copyWith(sessionStayMinutes: v));
                },
              ),
            ),
            SwitchListTile(
              title: const Text('Auto Reconnect'),
              subtitle: const Text('Reconnect automatically if network drops'),
              value: s.autoReconnect,
              onChanged: (v) => update(s.copyWith(autoReconnect: v)),
            ),
            SwitchListTile(
              title: const Text('Haptic Feedback'),
              subtitle: const Text('Subtle vibration on key and tab taps'),
              value: s.hapticFeedback,
              onChanged: (v) => update(s.copyWith(hapticFeedback: v)),
            ),
          ]),
          _card('Appearance & Theme', [
            SwitchListTile(
              title: const Text('AMOLED Pure Black'),
              subtitle: const Text('True #000000 background for OLED'),
              value: s.amoledMode,
              onChanged: (v) => update(s.copyWith(amoledMode: v)),
            ),
            ListTile(
              title: const Text('Theme Preset'),
              subtitle: Text(s.activePreset.name),
              trailing: DropdownButton<String>(
                value: s.themeId,
                underline: const SizedBox.shrink(),
                items: TerminalThemePreset.presets
                    .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                    .toList(),
                onChanged: (id) {
                  if (id != null) {
                    update(
                      s.copyWith(
                        themeId: id,
                        amoledMode: id == 'amoled',
                        clearCustomBackground: true,
                        clearCustomForeground: true,
                      ),
                    );
                  }
                },
              ),
            ),
            _colorRow(
              title: 'Background Color',
              selected: s.customBackgroundArgb,
              swatches: _bgSwatches,
              onPick: (argb) => update(
                s.copyWith(amoledMode: false, customBackgroundArgb: argb),
              ),
              onReset: () => update(s.copyWith(clearCustomBackground: true)),
            ),
            _colorRow(
              title: 'Text Color',
              selected: s.customForegroundArgb,
              swatches: _fgSwatches,
              onPick: (argb) => update(s.copyWith(customForegroundArgb: argb)),
              onReset: () => update(s.copyWith(clearCustomForeground: true)),
            ),
          ]),
          _card('Font & Cursor', [
            ListTile(
              title: const Text('Font Family'),
              trailing: DropdownButton<String>(
                value: s.fontFamily,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'monospace', child: Text('System Mono')),
                  DropdownMenuItem(value: 'serif', child: Text('Serif')),
                  DropdownMenuItem(value: 'sans-serif', child: Text('Sans-Serif')),
                ],
                onChanged: (v) {
                  if (v != null) update(s.copyWith(fontFamily: v));
                },
              ),
            ),
            _sliderTile(
              title: 'Font Size',
              valueLabel: '${s.fontSize.toStringAsFixed(0)} pt',
              value: s.fontSize,
              min: 9,
              max: 24,
              divisions: 15,
              onChanged: (v) => update(s.copyWith(fontSize: v)),
            ),
            _sliderTile(
              title: 'Line Height',
              valueLabel: s.lineHeight.toStringAsFixed(1),
              value: s.lineHeight,
              min: 1.0,
              max: 1.8,
              divisions: 8,
              onChanged: (v) => update(s.copyWith(lineHeight: v)),
            ),
            ListTile(
              title: const Text('Cursor Style'),
              trailing: DropdownButton<AppCursorStyle>(
                value: s.cursorStyle,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: AppCursorStyle.block, child: Text('Block')),
                  DropdownMenuItem(value: AppCursorStyle.underline, child: Text('Underline')),
                  DropdownMenuItem(value: AppCursorStyle.verticalBar, child: Text('Bar')),
                ],
                onChanged: (v) {
                  if (v != null) update(s.copyWith(cursorStyle: v));
                },
              ),
            ),
            SwitchListTile(
              title: const Text('Cursor Blinking'),
              value: s.cursorBlink,
              onChanged: (v) => update(s.copyWith(cursorBlink: v)),
            ),
          ]),
          _card('Layout & Keyboard', [
            ListTile(
              title: const Text('Scrollback Buffer'),
              trailing: DropdownButton<int>(
                value: s.scrollbackLines,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 1000, child: Text('1,000 lines')),
                  DropdownMenuItem(value: 5000, child: Text('5,000 lines')),
                  DropdownMenuItem(value: 10000, child: Text('10,000 lines')),
                  DropdownMenuItem(value: 20000, child: Text('20,000 lines')),
                ],
                onChanged: (v) {
                  if (v != null) update(s.copyWith(scrollbackLines: v));
                },
              ),
            ),
            _sliderTile(
              title: 'Horizontal Padding',
              valueLabel: '${s.paddingHorizontal.toStringAsFixed(0)} px',
              value: s.paddingHorizontal,
              min: 0,
              max: 24,
              divisions: 12,
              onChanged: (v) => update(s.copyWith(paddingHorizontal: v)),
            ),
            _sliderTile(
              title: 'Vertical Padding',
              valueLabel: '${s.paddingVertical.toStringAsFixed(0)} px',
              value: s.paddingVertical,
              min: 0,
              max: 20,
              divisions: 10,
              onChanged: (v) => update(s.copyWith(paddingVertical: v)),
            ),
            SwitchListTile(
              title: const Text('Show PC Keyboard Toolbar'),
              value: s.showKeyboardToolbar,
              onChanged: (v) => update(s.copyWith(showKeyboardToolbar: v)),
            ),
            ListTile(
              title: const Text('Keyboard Layout'),
              trailing: DropdownButton<KeyboardToolbarLayout>(
                value: s.keyboardLayout,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: KeyboardToolbarLayout.compact, child: Text('Compact')),
                  DropdownMenuItem(value: KeyboardToolbarLayout.full, child: Text('Full (Expandable)')),
                  DropdownMenuItem(value: KeyboardToolbarLayout.expanded, child: Text('Always Expanded')),
                ],
                onChanged: (v) {
                  if (v != null) update(s.copyWith(keyboardLayout: v));
                },
              ),
            ),
            SwitchListTile(
              title: const Text('Full-screen Mode'),
              value: s.fullScreen,
              onChanged: (v) => update(s.copyWith(fullScreen: v)),
            ),
            SwitchListTile(
              title: const Text('Landscape Mode'),
              value: s.landscapeMode,
              onChanged: (v) => update(s.copyWith(landscapeMode: v)),
            ),
          ]),
          _card('About', [
            ListTile(
              leading: const Icon(Icons.terminal, color: Color(0xFF58A6FF)),
              title: const Text('Terminal'),
              subtitle: const Text('Built by NetAnkur'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _sliderTile({
    required String title,
    required String valueLabel,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(title),
                const Spacer(),
                Text(
                  valueLabel,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF8B949E),
                  ),
                ),
              ],
            ),
            Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ],
        ),
      );

  Widget _colorRow({
    required String title,
    required int? selected,
    required List<int> swatches,
    required ValueChanged<int> onPick,
    required VoidCallback onReset,
  }) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(title, style: const TextStyle(fontSize: 14)),
                const Spacer(),
                if (selected != null)
                  TextButton(onPressed: onReset, child: const Text('Reset')),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              children: swatches.map((argb) {
                final isSel = selected == argb;
                return GestureDetector(
                  onTap: () => onPick(argb),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Color(argb),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSel ? const Color(0xFF58A6FF) : const Color(0xFF30363D),
                        width: isSel ? 2.5 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
}
