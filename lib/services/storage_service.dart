import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/extra_models.dart';
import '../models/ssh_profile.dart';
import '../models/terminal_settings.dart';
import 'secure_storage_service.dart';

class AppStateProvider extends ChangeNotifier {
  static const _profilesKey = 'ssh_profiles_v1';
  static const _historyKey = 'ssh_history_v1';
  static const _settingsKey = 'terminal_settings_v1';
  static const _snippetsKey = 'ssh_snippets_v1';
  static const _keysKey = 'ssh_stored_keys_v1';
  static const _knownHostsKey = 'ssh_known_hosts_v1';
  static const _lastActiveProfileKey = 'ssh_last_active_profile_v1';

  final SecureStorageService secureStorage = SecureStorageService();

  List<SshProfile> _profiles = [];
  List<ConnectionHistoryEntry> _history = [];
  List<CommandSnippet> _snippets = List<CommandSnippet>.from(CommandSnippet.defaults());
  List<StoredSshKey> _storedKeys = [];
  List<KnownHostEntry> _knownHosts = [];
  TerminalSettings _settings = const TerminalSettings();
  String? _lastActiveProfileId;
  bool _initialized = false;

  List<SshProfile> get profiles => List.unmodifiable(_profiles);
  List<ConnectionHistoryEntry> get history => List.unmodifiable(_history);
  List<CommandSnippet> get snippets => List.unmodifiable(_snippets);
  List<StoredSshKey> get storedKeys => List.unmodifiable(_storedKeys);
  List<KnownHostEntry> get knownHosts => List.unmodifiable(_knownHosts);
  TerminalSettings get settings => _settings;
  String? get lastActiveProfileId => _lastActiveProfileId;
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

    final rawSnippets = prefs.getString(_snippetsKey);
    if (rawSnippets != null && rawSnippets.isNotEmpty) {
      try {
        _snippets = CommandSnippet.decodeList(rawSnippets);
      } catch (_) {
        _snippets = List<CommandSnippet>.from(CommandSnippet.defaults());
      }
    }

    final rawKeys = prefs.getString(_keysKey);
    if (rawKeys != null && rawKeys.isNotEmpty) {
      try {
        _storedKeys = StoredSshKey.decodeList(rawKeys);
      } catch (_) {
        _storedKeys = [];
      }
    }

    final rawKnownHosts = prefs.getString(_knownHostsKey);
    if (rawKnownHosts != null && rawKnownHosts.isNotEmpty) {
      try {
        _knownHosts = KnownHostEntry.decodeList(rawKnownHosts);
      } catch (_) {
        _knownHosts = [];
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

    _lastActiveProfileId = prefs.getString(_lastActiveProfileKey);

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

  Future<void> _persistSnippets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_snippetsKey, CommandSnippet.encodeList(_snippets));
  }

  Future<void> _persistKeys() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keysKey, StoredSshKey.encodeList(_storedKeys));
  }

  Future<void> _persistKnownHosts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_knownHostsKey, KnownHostEntry.encodeList(_knownHosts));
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
    _lastActiveProfileId = profileId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastActiveProfileKey, profileId);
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

  Future<void> saveSnippet(CommandSnippet snippet) async {
    final idx = _snippets.indexWhere((s) => s.id == snippet.id);
    if (idx >= 0) {
      _snippets[idx] = snippet;
    } else {
      _snippets.insert(0, snippet);
    }
    await _persistSnippets();
    notifyListeners();
  }

  Future<void> deleteSnippet(String id) async {
    _snippets.removeWhere((s) => s.id == id);
    await _persistSnippets();
    notifyListeners();
  }

  Future<int> addSnippetsBulk(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    final list = decoded is List ? decoded : [decoded];
    var added = 0;
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final title = (item['title'] as String?)?.trim() ?? '';
        final command = (item['command'] as String?)?.trim() ?? '';
        if (title.isEmpty || command.isEmpty) continue;
        final id = (item['id'] as String?)?.isNotEmpty == true
            ? item['id'] as String
            : 'snip_${DateTime.now().microsecondsSinceEpoch}_$added';
        _snippets.removeWhere((s) => s.id == id);
        _snippets.insert(
          0,
          CommandSnippet(
            id: id,
            title: title,
            command: command,
            group: item['group'] as String?,
            autoExecute: item['autoExecute'] as bool? ?? true,
          ),
        );
        added++;
      }
    }
    if (added > 0) {
      await _persistSnippets();
      notifyListeners();
    }
    return added;
  }

  Future<void> clearAllSnippets() async {
    _snippets.clear();
    await _persistSnippets();
    notifyListeners();
  }

  String exportSnippetsJson() => const JsonEncoder.withIndent('  ')
      .convert(_snippets.map((e) => e.toJson()).toList());

  Future<void> saveStoredKey(StoredSshKey key, String privateKeyPem) async {
    _storedKeys.insert(0, key);
    await secureStorage.savePrivateKey('key_${key.id}', privateKeyPem);
    await _persistKeys();
    notifyListeners();
  }

  Future<String?> getStoredPrivateKey(String keyId) =>
      secureStorage.getPrivateKey('key_$keyId');

  Future<void> deleteStoredKey(String keyId) async {
    _storedKeys.removeWhere((k) => k.id == keyId);
    await secureStorage.deleteCredentials('key_$keyId');
    await _persistKeys();
    notifyListeners();
  }

  Future<void> trustHost(KnownHostEntry entry) async {
    _knownHosts.removeWhere((h) => h.hostPort == entry.hostPort);
    _knownHosts.insert(0, entry);
    await _persistKnownHosts();
    notifyListeners();
  }

  Future<void> removeKnownHost(String hostPort) async {
    _knownHosts.removeWhere((h) => h.hostPort == hostPort);
    await _persistKnownHosts();
    notifyListeners();
  }

  Future<void> updateSettings(TerminalSettings newSettings) async {
    _settings = newSettings;
    await _persistSettings();
    notifyListeners();
  }

  String exportBackupJson() => const JsonEncoder.withIndent('  ').convert({
        'version': 1,
        'app': 'Terminal by NetAnkur',
        'profiles': _profiles.map((e) => e.toJson()).toList(),
        'snippets': _snippets.map((e) => e.toJson()).toList(),
        'settings': _settings.toJson(),
      });

  Future<void> importBackupJson(String rawJson) async {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    if (map['profiles'] is List) {
      _profiles = (map['profiles'] as List)
          .map((e) => SshProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      await _persistProfiles();
    }
    if (map['snippets'] is List) {
      _snippets = (map['snippets'] as List)
          .map((e) => CommandSnippet.fromJson(e as Map<String, dynamic>))
          .toList();
      await _persistSnippets();
    }
    if (map['settings'] is Map<String, dynamic>) {
      _settings = TerminalSettings.fromJson(map['settings'] as Map<String, dynamic>);
      await _persistSettings();
    }
    notifyListeners();
  }
}
