import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import 'terminal_theme_preset.dart';

enum AppCursorStyle { block, underline, verticalBar }

enum KeyboardToolbarLayout { compact, full, expanded }

class TerminalSettings {
  final String themeId;
  final bool amoledMode;
  final String fontFamily;
  final double fontSize;
  final double lineHeight;
  final AppCursorStyle cursorStyle;
  final bool cursorBlink;
  final int scrollbackLines;
  final double paddingHorizontal;
  final double paddingVertical;
  final bool fullScreen;
  final bool landscapeMode;
  final bool keepScreenOn;
  final bool showKeyboardToolbar;
  final KeyboardToolbarLayout keyboardLayout;
  final int? customBackgroundArgb;
  final int? customForegroundArgb;
  final bool lineWrap;
  final int sessionStayMinutes;
  final bool hapticFeedback;
  final bool bellSound;
  final bool autoReconnect;
  final bool splitViewLandscape;

  const TerminalSettings({
    this.themeId = 'netankur_dark',
    this.amoledMode = false,
    this.fontFamily = 'monospace',
    this.fontSize = 13.0,
    this.lineHeight = 1.2,
    this.cursorStyle = AppCursorStyle.block,
    this.cursorBlink = true,
    this.scrollbackLines = 5000,
    this.paddingHorizontal = 6.0,
    this.paddingVertical = 4.0,
    this.fullScreen = false,
    this.landscapeMode = false,
    this.keepScreenOn = true,
    this.showKeyboardToolbar = true,
    this.keyboardLayout = KeyboardToolbarLayout.full,
    this.customBackgroundArgb,
    this.customForegroundArgb,
    this.lineWrap = true,
    this.sessionStayMinutes = 0,
    this.hapticFeedback = true,
    this.bellSound = false,
    this.autoReconnect = true,
    this.splitViewLandscape = false,
  });

  TerminalThemePreset get activePreset =>
      TerminalThemePreset.byId(amoledMode ? 'amoled' : themeId);

  TerminalTheme resolveTerminalTheme() {
    final base = activePreset.theme;
    final bg = amoledMode
        ? const Color(0xFF000000)
        : (customBackgroundArgb != null
            ? Color(customBackgroundArgb!)
            : base.background);
    final fg = customForegroundArgb != null
        ? Color(customForegroundArgb!)
        : base.foreground;
    return TerminalTheme(
      cursor: base.cursor,
      selection: base.selection,
      foreground: fg,
      background: bg,
      black: base.black,
      white: base.white,
      red: base.red,
      green: base.green,
      yellow: base.yellow,
      blue: base.blue,
      magenta: base.magenta,
      cyan: base.cyan,
      brightBlack: base.brightBlack,
      brightRed: base.brightRed,
      brightGreen: base.brightGreen,
      brightYellow: base.brightYellow,
      brightBlue: base.brightBlue,
      brightMagenta: base.brightMagenta,
      brightCyan: base.brightCyan,
      brightWhite: base.brightWhite,
      searchHitBackground: base.searchHitBackground,
      searchHitBackgroundCurrent: base.searchHitBackgroundCurrent,
      searchHitForeground: base.searchHitForeground,
    );
  }

  TerminalCursorType get xtermCursorType {
    switch (cursorStyle) {
      case AppCursorStyle.underline:
        return TerminalCursorType.underline;
      case AppCursorStyle.verticalBar:
        return TerminalCursorType.verticalBar;
      case AppCursorStyle.block:
        return TerminalCursorType.block;
    }
  }

  TerminalSettings copyWith({
    String? themeId,
    bool? amoledMode,
    String? fontFamily,
    double? fontSize,
    double? lineHeight,
    AppCursorStyle? cursorStyle,
    bool? cursorBlink,
    int? scrollbackLines,
    double? paddingHorizontal,
    double? paddingVertical,
    bool? fullScreen,
    bool? landscapeMode,
    bool? keepScreenOn,
    bool? showKeyboardToolbar,
    KeyboardToolbarLayout? keyboardLayout,
    int? customBackgroundArgb,
    bool clearCustomBackground = false,
    int? customForegroundArgb,
    bool clearCustomForeground = false,
    bool? lineWrap,
    int? sessionStayMinutes,
    bool? hapticFeedback,
    bool? bellSound,
    bool? autoReconnect,
    bool? splitViewLandscape,
  }) {
    return TerminalSettings(
      themeId: themeId ?? this.themeId,
      amoledMode: amoledMode ?? this.amoledMode,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      cursorStyle: cursorStyle ?? this.cursorStyle,
      cursorBlink: cursorBlink ?? this.cursorBlink,
      scrollbackLines: scrollbackLines ?? this.scrollbackLines,
      paddingHorizontal: paddingHorizontal ?? this.paddingHorizontal,
      paddingVertical: paddingVertical ?? this.paddingVertical,
      fullScreen: fullScreen ?? this.fullScreen,
      landscapeMode: landscapeMode ?? this.landscapeMode,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      showKeyboardToolbar: showKeyboardToolbar ?? this.showKeyboardToolbar,
      keyboardLayout: keyboardLayout ?? this.keyboardLayout,
      customBackgroundArgb: clearCustomBackground
          ? null
          : (customBackgroundArgb ?? this.customBackgroundArgb),
      customForegroundArgb: clearCustomForeground
          ? null
          : (customForegroundArgb ?? this.customForegroundArgb),
      lineWrap: lineWrap ?? this.lineWrap,
      sessionStayMinutes: sessionStayMinutes ?? this.sessionStayMinutes,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      bellSound: bellSound ?? this.bellSound,
      autoReconnect: autoReconnect ?? this.autoReconnect,
      splitViewLandscape: splitViewLandscape ?? this.splitViewLandscape,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'amoledMode': amoledMode,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'cursorStyle': cursorStyle.name,
        'cursorBlink': cursorBlink,
        'scrollbackLines': scrollbackLines,
        'paddingHorizontal': paddingHorizontal,
        'paddingVertical': paddingVertical,
        'fullScreen': fullScreen,
        'landscapeMode': landscapeMode,
        'keepScreenOn': keepScreenOn,
        'showKeyboardToolbar': showKeyboardToolbar,
        'keyboardLayout': keyboardLayout.name,
        'customBackgroundArgb': customBackgroundArgb,
        'customForegroundArgb': customForegroundArgb,
        'lineWrap': lineWrap,
        'sessionStayMinutes': sessionStayMinutes,
        'hapticFeedback': hapticFeedback,
        'bellSound': bellSound,
        'autoReconnect': autoReconnect,
        'splitViewLandscape': splitViewLandscape,
      };

  factory TerminalSettings.fromJson(Map<String, dynamic> json) {
    return TerminalSettings(
      themeId: json['themeId'] as String? ?? 'netankur_dark',
      amoledMode: json['amoledMode'] as bool? ?? false,
      fontFamily: json['fontFamily'] as String? ?? 'monospace',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 13.0,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.2,
      cursorStyle: AppCursorStyle.values.firstWhere(
        (e) => e.name == json['cursorStyle'],
        orElse: () => AppCursorStyle.block,
      ),
      cursorBlink: json['cursorBlink'] as bool? ?? true,
      scrollbackLines: json['scrollbackLines'] as int? ?? 5000,
      paddingHorizontal: (json['paddingHorizontal'] as num?)?.toDouble() ?? 6.0,
      paddingVertical: (json['paddingVertical'] as num?)?.toDouble() ?? 4.0,
      fullScreen: json['fullScreen'] as bool? ?? false,
      landscapeMode: json['landscapeMode'] as bool? ?? false,
      keepScreenOn: json['keepScreenOn'] as bool? ?? true,
      showKeyboardToolbar: json['showKeyboardToolbar'] as bool? ?? true,
      keyboardLayout: KeyboardToolbarLayout.values.firstWhere(
        (e) => e.name == json['keyboardLayout'],
        orElse: () => KeyboardToolbarLayout.full,
      ),
      customBackgroundArgb: json['customBackgroundArgb'] as int?,
      customForegroundArgb: json['customForegroundArgb'] as int?,
      lineWrap: json['lineWrap'] as bool? ?? true,
      sessionStayMinutes: json['sessionStayMinutes'] as int? ?? 0,
      hapticFeedback: json['hapticFeedback'] as bool? ?? true,
      bellSound: json['bellSound'] as bool? ?? false,
      autoReconnect: json['autoReconnect'] as bool? ?? true,
      splitViewLandscape: json['splitViewLandscape'] as bool? ?? false,
    );
  }

  String encode() => jsonEncode(toJson());
  factory TerminalSettings.decode(String raw) =>
      TerminalSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
