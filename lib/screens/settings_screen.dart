import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/terminal_settings.dart';
import '../models/terminal_theme_preset.dart';
import '../services/storage_service.dart';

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

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final s = appState.settings;

    Future<void> update(TerminalSettings next) => appState.updateSettings(next);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _sectionHeader('Appearance & Theme'),
          SwitchListTile(
            title: const Text('AMOLED Pure Black'),
            subtitle: const Text('True #000000 background for OLED battery savings'),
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
            title: 'Custom Background Color',
            selected: s.customBackgroundArgb,
            swatches: _bgSwatches,
            onPick: (argb) => update(
              s.copyWith(
                amoledMode: false,
                customBackgroundArgb: argb,
              ),
            ),
            onReset: () => update(s.copyWith(clearCustomBackground: true)),
          ),
          _colorRow(
            title: 'Custom Text Color',
            selected: s.customForegroundArgb,
            swatches: _fgSwatches,
            onPick: (argb) => update(s.copyWith(customForegroundArgb: argb)),
            onReset: () => update(s.copyWith(clearCustomForeground: true)),
          ),
          const Divider(height: 1),
          _sectionHeader('Font & Cursor'),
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
                DropdownMenuItem(
                  value: AppCursorStyle.underline,
                  child: Text('Underline'),
                ),
                DropdownMenuItem(
                  value: AppCursorStyle.verticalBar,
                  child: Text('Bar'),
                ),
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
          const Divider(height: 1),
          _sectionHeader('Terminal & Layout'),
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
                DropdownMenuItem(
                  value: KeyboardToolbarLayout.compact,
                  child: Text('Compact'),
                ),
                DropdownMenuItem(
                  value: KeyboardToolbarLayout.full,
                  child: Text('Full (Expandable)'),
                ),
                DropdownMenuItem(
                  value: KeyboardToolbarLayout.expanded,
                  child: Text('Always Expanded'),
                ),
              ],
              onChanged: (v) {
                if (v != null) update(s.copyWith(keyboardLayout: v));
              },
            ),
          ),
          SwitchListTile(
            title: const Text('Full-screen Mode'),
            subtitle: const Text('Hide Android status and navigation bars'),
            value: s.fullScreen,
            onChanged: (v) => update(s.copyWith(fullScreen: v)),
          ),
          SwitchListTile(
            title: const Text('Landscape Mode'),
            subtitle: const Text('Lock orientation to landscape for desktop layout'),
            value: s.landscapeMode,
            onChanged: (v) => update(s.copyWith(landscapeMode: v)),
          ),
          const Divider(height: 1),
          _sectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.terminal, color: Color(0xFF58A6FF)),
            title: Text('Terminal'),
            subtitle: Text('Developer: NetAnkur • Package: com.ad.terminal\nVersion 1.0.0 • ARM64-v8a'),
            isThreeLine: true,
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: Color(0xFF58A6FF),
        ),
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
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
  }

  Widget _colorRow({
    required String title,
    required int? selected,
    required List<int> swatches,
    required ValueChanged<int> onPick,
    required VoidCallback onReset,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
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
                  width: 28,
                  height: 28,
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
}
