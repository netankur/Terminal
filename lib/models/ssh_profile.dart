import 'dart:convert';

enum AuthType { password, privateKey }

class SshProfile {
  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final AuthType authType;
  final String? group;
  final String? initialCommand;
  final DateTime createdAt;
  final DateTime? lastConnectedAt;

  const SshProfile({
    required this.id,
    required this.name,
    required this.host,
    this.port = 22,
    required this.username,
    this.authType = AuthType.password,
    this.group,
    this.initialCommand,
    required this.createdAt,
    this.lastConnectedAt,
  });

  String get displayLabel => name.trim().isNotEmpty ? name : '$username@$host';
  String get addressLabel => '$username@$host:$port';

  SshProfile copyWith({
    String? id,
    String? name,
    String? host,
    int? port,
    String? username,
    AuthType? authType,
    String? group,
    String? initialCommand,
    DateTime? createdAt,
    DateTime? lastConnectedAt,
  }) {
    return SshProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      authType: authType ?? this.authType,
      group: group ?? this.group,
      initialCommand: initialCommand ?? this.initialCommand,
      createdAt: createdAt ?? this.createdAt,
      lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'host': host,
        'port': port,
        'username': username,
        'authType': authType.name,
        'group': group,
        'initialCommand': initialCommand,
        'createdAt': createdAt.toIso8601String(),
        'lastConnectedAt': lastConnectedAt?.toIso8601String(),
      };

  factory SshProfile.fromJson(Map<String, dynamic> json) {
    return SshProfile(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      host: json['host'] as String,
      port: json['port'] as int? ?? 22,
      username: json['username'] as String? ?? 'root',
      authType: (json['authType'] as String?) == AuthType.privateKey.name
          ? AuthType.privateKey
          : AuthType.password,
      group: json['group'] as String?,
      initialCommand: json['initialCommand'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      lastConnectedAt: json['lastConnectedAt'] != null
          ? DateTime.tryParse(json['lastConnectedAt'] as String)
          : null,
    );
  }

  static String encodeList(List<SshProfile> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<SshProfile> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => SshProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class ConnectionHistoryEntry {
  final String id;
  final String profileId;
  final String label;
  final String address;
  final DateTime connectedAt;
  final bool success;
  final String? errorMessage;

  const ConnectionHistoryEntry({
    required this.id,
    required this.profileId,
    required this.label,
    required this.address,
    required this.connectedAt,
    required this.success,
    this.errorMessage,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'label': label,
        'address': address,
        'connectedAt': connectedAt.toIso8601String(),
        'success': success,
        'errorMessage': errorMessage,
      };

  factory ConnectionHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ConnectionHistoryEntry(
      id: json['id'] as String,
      profileId: json['profileId'] as String? ?? '',
      label: json['label'] as String? ?? '',
      address: json['address'] as String? ?? '',
      connectedAt: DateTime.tryParse(json['connectedAt'] as String? ?? '') ??
          DateTime.now(),
      success: json['success'] as bool? ?? false,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  static String encodeList(List<ConnectionHistoryEntry> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ConnectionHistoryEntry> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => ConnectionHistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
