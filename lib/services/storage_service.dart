import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ssh_profile.dart';
import '../models/terminal_settings.dart';
import 'secure_storage_service.dart';

class AppStateProvider extends ChangeNotifier {
  static const _profilesKey = 'ssh_profiles_v1';
  static const _historyKey = 'ssh_history_v1';
  static const _settingsKey = 'terminal_settings_v1';

  final SecureStorageService secureStorage = SecureStorageService();

  List<SshProfile> _profiles = [];
  List<ConnectionHistoryEntry> _history = [];
  TerminalSettings _settings = const TerminalSettings();
  bool _initialized = false;

  List<SshProfile> get profiles => List.unmodifiable(_profiles);
  List<ConnectionHistoryEntry> get history => List.unmodifiable(_history);
  TerminalSettings get settings => _settings;
  bool get initialized => _initialized;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final rawProfiles = prefs.getString(_profilesKey);
    if (rawProfiles != null && rawProfiles.isNotEmpty) {
      try {
        _profiles = SshProfile.decodeList(rawProfiles);
      } catch (_) {
        _profiles = [];
      }
    }

    final rawHistory = prefs.getString(_historyKey);
    if (rawHistory != null && rawHistory.isNotEmpty) {
      try {
        _history = ConnectionHistoryEntry.decodeList(rawHistory);
      } catch (_) {
        _history = [];
      }
    }

    final rawSettings = prefs.getString(_settingsKey);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        _settings = TerminalSettings.decode(rawSettings);
      } catch (_) {
        _settings = const TerminalSettings();
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> _persistProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profilesKey, SshProfile.encodeList(_profiles));
  }

  Future<void> _persistHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, ConnectionHistoryEntry.encodeList(_history));
  }

  Future<void> _persistSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, _settings.encode());
  }

  Future<void> saveProfile(
    SshProfile profile, {
    String? password,
    String? privateKey,
    String? passphrase,
  }) async {
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index >= 0) {
      _profiles[index] = profile;
    } else {
      _profiles.insert(0, profile);
    }

    if (profile.authType == AuthType.password && password != null && password.isNotEmpty) {
      await secureStorage.savePassword(profile.id, password);
    } else if (profile.authType == AuthType.privateKey &&
        privateKey != null &&
        privateKey.isNotEmpty) {
      await secureStorage.savePrivateKey(
        profile.id,
        privateKey,
        passphrase: passphrase,
      );
    }

    await _persistProfiles();
    notifyListeners();
  }

  Future<void> deleteProfile(String profileId) async {
    _profiles.removeWhere((p) => p.id == profileId);
    await secureStorage.deleteCredentials(profileId);
    await _persistProfiles();
    notifyListeners();
  }

  Future<void> markConnected(String profileId) async {
    final index = _profiles.indexWhere((p) => p.id == profileId);
    if (index >= 0) {
      _profiles[index] = _profiles[index].copyWith(
        lastConnectedAt: DateTime.now(),
      );
      await _persistProfiles();
      notifyListeners();
    }
  }

  Future<void> addHistory(ConnectionHistoryEntry entry) async {
    _history.insert(0, entry);
    if (_history.length > 100) {
      _history = _history.sublist(0, 100);
    }
    await _persistHistory();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history.clear();
    await _persistHistory();
    notifyListeners();
  }

  Future<void> updateSettings(TerminalSettings newSettings) async {
    _settings = newSettings;
    await _persistSettings();
    notifyListeners();
  }
}
