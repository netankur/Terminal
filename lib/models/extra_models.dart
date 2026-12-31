import 'dart:convert';

class CommandSnippet {
  final String id;
  final String title;
  final String command;
  final String? group;
  final bool autoExecute;

  const CommandSnippet({
    required this.id,
    required this.title,
    required this.command,
    this.group,
    this.autoExecute = true,
  });

  CommandSnippet copyWith({
    String? id,
    String? title,
    String? command,
    String? group,
    bool? autoExecute,
  }) =>
      CommandSnippet(
        id: id ?? this.id,
        title: title ?? this.title,
        command: command ?? this.command,
        group: group ?? this.group,
        autoExecute: autoExecute ?? this.autoExecute,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'command': command,
        'group': group,
        'autoExecute': autoExecute,
      };

  factory CommandSnippet.fromJson(Map<String, dynamic> json) => CommandSnippet(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        command: json['command'] as String? ?? '',
        group: json['group'] as String?,
        autoExecute: json['autoExecute'] as bool? ?? true,
      );

  static String encodeList(List<CommandSnippet> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<CommandSnippet> decodeList(String raw) =>
      (jsonDecode(raw) as List<dynamic>)
          .map((e) => CommandSnippet.fromJson(e as Map<String, dynamic>))
          .toList();

  static List<CommandSnippet> defaults() => const [
        CommandSnippet(
          id: 'snip_htop',
          title: 'System Monitor',
          command: 'htop || top',
          group: 'System',
        ),
        CommandSnippet(
          id: 'snip_disk',
          title: 'Disk Usage',
          command: 'df -h',
          group: 'System',
        ),
        CommandSnippet(
          id: 'snip_mem',
          title: 'Memory Info',
          command: 'free -h',
          group: 'System',
        ),
        CommandSnippet(
          id: 'snip_docker',
          title: 'Docker Containers',
          command: 'docker ps -a',
          group: 'Docker',
        ),
        CommandSnippet(
          id: 'snip_ports',
          title: 'Listening Ports',
          command: 'ss -tulnp',
          group: 'Network',
        ),
      ];
}

class StoredSshKey {
  final String id;
  final String name;
  final String publicKey;
  final String keyType;
  final DateTime createdAt;

  const StoredSshKey({
    required this.id,
    required this.name,
    required this.publicKey,
    this.keyType = 'ed25519',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'publicKey': publicKey,
        'keyType': keyType,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StoredSshKey.fromJson(Map<String, dynamic> json) => StoredSshKey(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Key',
        publicKey: json['publicKey'] as String? ?? '',
        keyType: json['keyType'] as String? ?? 'ed25519',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  static String encodeList(List<StoredSshKey> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<StoredSshKey> decodeList(String raw) =>
      (jsonDecode(raw) as List<dynamic>)
          .map((e) => StoredSshKey.fromJson(e as Map<String, dynamic>))
          .toList();
}

class KnownHostEntry {
  final String hostPort;
  final String keyType;
  final String fingerprint;
  final DateTime trustedAt;

  const KnownHostEntry({
    required this.hostPort,
    required this.keyType,
    required this.fingerprint,
    required this.trustedAt,
  });

  Map<String, dynamic> toJson() => {
        'hostPort': hostPort,
        'keyType': keyType,
        'fingerprint': fingerprint,
        'trustedAt': trustedAt.toIso8601String(),
      };

  factory KnownHostEntry.fromJson(Map<String, dynamic> json) => KnownHostEntry(
        hostPort: json['hostPort'] as String,
        keyType: json['keyType'] as String? ?? 'ssh-ed25519',
        fingerprint: json['fingerprint'] as String? ?? '',
        trustedAt: DateTime.tryParse(json['trustedAt'] as String? ?? '') ??
            DateTime.now(),
      );

  static String encodeList(List<KnownHostEntry> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<KnownHostEntry> decodeList(String raw) =>
      (jsonDecode(raw) as List<dynamic>)
          .map((e) => KnownHostEntry.fromJson(e as Map<String, dynamic>))
          .toList();
}

class PortForwardRule {
  final String id;
  final String label;
  final int localPort;
  final String remoteHost;
  final int remotePort;
  final bool active;

  const PortForwardRule({
    required this.id,
    required this.label,
    required this.localPort,
    required this.remoteHost,
    required this.remotePort,
    this.active = false,
  });

  PortForwardRule copyWith({bool? active}) => PortForwardRule(
        id: id,
        label: label,
        localPort: localPort,
        remoteHost: remoteHost,
        remotePort: remotePort,
        active: active ?? this.active,
      );
}
