import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _versionLabel = '...';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _versionLabel = 'v${info.version} (${info.buildNumber})';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _versionLabel = 'v1.0.0');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Material(
            color: const Color(0xFF161B22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFF21262D)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D1117),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF30363D)),
                    ),
                    child: const Icon(
                      Icons.terminal_rounded,
                      size: 34,
                      color: Color(0xFF58A6FF),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Terminal',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Built by NetAnkur',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF58A6FF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Version $_versionLabel',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                      color: Color(0xFF8B949E),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Material(
            color: const Color(0xFF161B22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFF21262D)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF58A6FF)),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LegalTextScreen(
                        title: 'Privacy Policy',
                        content: _privacyPolicyText,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFF21262D)),
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: Color(0xFF58A6FF)),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LegalTextScreen(
                        title: 'Terms of Service',
                        content: _termsText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LegalTextScreen extends StatelessWidget {
  final String title;
  final String content;

  const LegalTextScreen({
    super.key,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Material(
          color: const Color(0xFF161B22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF21262D)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              content,
              style: const TextStyle(
                fontSize: 13,
                height: 1.55,
                color: Color(0xFFC9D1D9),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const String _privacyPolicyText = '''
Privacy Policy — Terminal (Built by NetAnkur)
Last updated: December 2026

1. Local-First Data Storage
Terminal does not collect, track, sell, or transmit your personal data, SSH credentials, private keys, or terminal session contents to NetAnkur or any third party.

2. Credentials & Private Keys
All SSH passwords, private keys, and passphrases are stored locally on your device using Android's encrypted Keystore storage (flutter_secure_storage).

3. Network Connections
Network traffic is strictly between your device and the SSH/SFTP servers you explicitly choose to connect to.

4. Files & SFTP Transfers
Files you upload, download, or edit over SFTP are transferred directly between your device and the remote server. No copies are sent elsewhere.

5. Contact
For privacy questions, contact NetAnkur.
''';

const String _termsText = '''
Terms of Service — Terminal (Built by NetAnkur)
Last updated: December 2026

1. Acceptance of Terms
By installing or using Terminal, you agree to these Terms of Service.

2. Authorized Use
You agree to use Terminal only to access servers, systems, and files that you own or have explicit authorization to access.

3. Security Responsibility
You are solely responsible for safeguarding your SSH credentials, private keys, passphrases, and backup exports.

4. No Warranty
Terminal is provided "as is" without warranties of any kind. NetAnkur is not liable for any data loss, downtime, or damages arising from the use of this application.

5. Updates
These terms may be updated in future versions of the application.
''';
