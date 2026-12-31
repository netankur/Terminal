import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../models/sftp_models.dart';
import '../services/sftp_service.dart';
import '../services/ssh_session_manager.dart';
import '../widgets/app_toast.dart';

class SftpScreen extends StatefulWidget {
  final VoidCallback onOpenHosts;

  const SftpScreen({super.key, required this.onOpenHosts});

  @override
  State<SftpScreen> createState() => _SftpScreenState();
}

class _SftpScreenState extends State<SftpScreen> {
  final SftpService _sftp = SftpService();
  final TextEditingController _filterCtrl = TextEditingController();
  String? _attachedSessionId;
  String _filter = '';

  @override
  void dispose() {
    _filterCtrl.dispose();
    _sftp.detach();
    _sftp.dispose();
    super.dispose();
  }

  Future<void> _attachSession(SshTabSession session) async {
    final client = session.client;
    if (client == null) return;
    _attachedSessionId = session.id;
    await _sftp.attachClient(client);
  }

  Future<Directory> _resolveDownloadDirectory() async {
    try {
      final publicDownloads = Directory('/storage/emulated/0/Download/Terminal');
      if (!await publicDownloads.exists()) {
        await publicDownloads.create(recursive: true);
      }
      final probe = File('${publicDownloads.path}/.probe');
      await probe.writeAsString('ok');
      await probe.delete();
      return publicDownloads;
    } catch (_) {
      return await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    }
  }

  Future<void> _uploadFile() async {
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) return;
      final picked = files.single;
      File localFile;
      if (picked.path != null && picked.path!.isNotEmpty) {
        localFile = File(picked.path!);
      } else {
        final bytes = await picked.readAsBytes();
        final tmp = await getTemporaryDirectory();
        localFile = File('${tmp.path}/${picked.name}');
        await localFile.writeAsBytes(bytes);
      }

      if (mounted) AppToast.info(context, 'Uploading ${picked.name}...');
      final task = await _sftp.uploadFile(localFile);
      if (!mounted) return;
      if (task.status == TransferStatus.completed) {
        AppToast.success(context, 'Uploaded ${picked.name}');
      } else if (task.status == TransferStatus.cancelled) {
        AppToast.info(context, 'Upload cancelled');
      } else {
        AppToast.error(context, 'Upload failed: ${task.errorMessage}');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Upload error: $e');
    }
  }

  Future<void> _downloadFile(SftpEntry entry) async {
    try {
      final dir = await _resolveDownloadDirectory();
      if (mounted) AppToast.info(context, 'Downloading ${entry.name}...');
      final task = await _sftp.downloadFile(entry, dir.path);
      if (!mounted) return;
      if (task.status == TransferStatus.completed) {
        AppToast.success(context, 'Saved to ${task.localPath}');
      } else if (task.status == TransferStatus.cancelled) {
        AppToast.info(context, 'Download cancelled');
      } else {
        AppToast.error(context, 'Download failed: ${task.errorMessage}');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Download error: $e');
    }
  }

  Future<void> _editRemoteFile(SftpEntry entry) async {
    if (entry.size > 512 * 1024) {
      AppToast.error(context, 'File too large for quick editor (> 512 KB).');
      return;
    }
    try {
      final content = await _sftp.readTextFile(entry.fullPath);
      if (!mounted) return;
      final ctrl = TextEditingController(text: content);
      final saved = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(entry.name, style: const TextStyle(fontSize: 15)),
          content: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: ctrl,
              maxLines: 14,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(isDense: true),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (saved != null && mounted) {
        await _sftp.writeTextFile(entry.fullPath, saved);
        if (mounted) AppToast.success(context, 'Saved ${entry.name}');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Edit failed: $e');
    }
  }

  Future<void> _createFolder() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Folder'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Folder name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      try {
        await _sftp.createDirectory(name);
        if (mounted) AppToast.success(context, 'Created "$name"');
      } catch (e) {
        if (mounted) AppToast.error(context, 'Create failed: $e');
      }
    }
  }

  Future<void> _renameEntry(SftpEntry entry) async {
    final ctrl = TextEditingController(text: entry.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'New name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (newName != null && newName.isNotEmpty && newName != entry.name) {
      try {
        await _sftp.renameEntry(entry.fullPath, newName);
        if (mounted) AppToast.success(context, 'Renamed to "$newName"');
      } catch (e) {
        if (mounted) AppToast.error(context, 'Rename failed: $e');
      }
    }
  }

  Future<void> _moveEntry(SftpEntry entry) async {
    final ctrl = TextEditingController(text: entry.fullPath);
    final target = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Move to path'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Full destination path'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Move'),
          ),
        ],
      ),
    );
    if (target != null && target.isNotEmpty && target != entry.fullPath) {
      try {
        await _sftp.moveEntry(entry.fullPath, target);
        if (mounted) AppToast.success(context, 'Moved to $target');
      } catch (e) {
        if (mounted) AppToast.error(context, 'Move failed: $e');
      }
    }
  }

  Future<void> _deleteEntry(SftpEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete'),
        content: Text('Delete "${entry.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDA3633)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _sftp.deleteEntry(entry);
        if (mounted) AppToast.success(context, 'Deleted "${entry.name}"');
      } catch (e) {
        if (mounted) AppToast.error(context, 'Delete failed: $e');
      }
    }
  }

  void _showTransfersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: _sftp,
        builder: (_, _) {
          final transfers = _sftp.transfers;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Transfers',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      if (transfers.isNotEmpty)
                        TextButton(
                          onPressed: _sftp.clearFinishedTransfers,
                          child: const Text('Clear finished'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (transfers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No active or recent transfers.'),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: transfers.length,
                        itemBuilder: (_, i) {
                          final t = transfers[i];
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              t.direction == TransferDirection.upload
                                  ? Icons.upload_rounded
                                  : Icons.download_rounded,
                              color: t.status == TransferStatus.completed
                                  ? const Color(0xFF3FB950)
                                  : t.status == TransferStatus.failed
                                      ? const Color(0xFFFF7B72)
                                      : const Color(0xFF58A6FF),
                            ),
                            title: Text(t.fileName, overflow: TextOverflow.ellipsis),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (t.status == TransferStatus.inProgress)
                                  LinearProgressIndicator(value: t.progress),
                                Text(
                                  '${formatFileSize(t.transferredBytes)} / ${formatFileSize(t.totalBytes)} • ${t.status.name}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                            trailing: t.status == TransferStatus.inProgress
                                ? IconButton(
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: () => _sftp.cancelTransfer(t.id),
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionManager = context.watch<SshSessionManager>();
    final connected = sessionManager.sessions
        .where((s) => s.status == SessionStatus.connected && s.client != null)
        .toList();

    if (connected.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('SFTP Browser')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.folder_off_outlined, size: 48, color: Color(0xFF8B949E)),
                const SizedBox(height: 12),
                const Text(
                  'No active SSH session',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Connect to a server first to browse and transfer files over SFTP.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF8B949E)),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: widget.onOpenHosts,
                  icon: const Icon(Icons.dns_outlined),
                  label: const Text('Open Hosts'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final selectedSession = connected.firstWhere(
      (s) => s.id == _attachedSessionId,
      orElse: () => connected.first,
    );

    if (_attachedSessionId != selectedSession.id || !_sftp.isConnected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _attachedSessionId != selectedSession.id) {
          _attachSession(selectedSession);
        }
      });
    }

    return ListenableBuilder(
      listenable: _sftp,
      builder: (context, _) {
        final activeCount = _sftp.transfers
            .where((t) => t.status == TransferStatus.inProgress)
            .length;
        final visibleEntries = _filter.isEmpty
            ? _sftp.entries
            : _sftp.entries
                .where((e) => e.name.toLowerCase().contains(_filter.toLowerCase()))
                .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('SFTP'),
            actions: [
              IconButton(
                tooltip: 'Transfers',
                onPressed: _showTransfersSheet,
                icon: Badge(
                  isLabelVisible: activeCount > 0,
                  label: Text('$activeCount'),
                  child: const Icon(Icons.swap_vert),
                ),
              ),
              IconButton(
                tooltip: 'New Folder',
                onPressed: _sftp.isConnected ? _createFolder : null,
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
              IconButton(
                tooltip: 'Upload File',
                onPressed: _sftp.isConnected ? _uploadFile : null,
                icon: const Icon(Icons.upload_file),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _sftp.isConnected
                    ? () => _sftp.listDirectory(_sftp.currentPath)
                    : () => _attachSession(selectedSession),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: Column(
            children: [
              Container(
                color: const Color(0xFF161B22),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.arrow_upward, size: 18),
                      onPressed: _sftp.isConnected ? _sftp.goUp : null,
                    ),
                    Expanded(
                      child: Text(
                        _sftp.currentPath,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Color(0xFF58A6FF),
                        ),
                      ),
                    ),
                    DropdownButton<String>(
                      value: selectedSession.id,
                      underline: const SizedBox.shrink(),
                      isDense: true,
                      items: connected
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                s.profile.displayLabel,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        final target = connected.firstWhere((s) => s.id == id);
                        _attachSession(target);
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                child: TextField(
                  controller: _filterCtrl,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Filter files...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    suffixIcon: _filter.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              _filterCtrl.clear();
                              setState(() => _filter = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (v) => setState(() => _filter = v),
                ),
              ),
              if (_sftp.loading) const LinearProgressIndicator(minHeight: 2),
              if (_sftp.error != null)
                Container(
                  width: double.infinity,
                  color: const Color(0xFF3D1D1D),
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    _sftp.error!,
                    style: const TextStyle(color: Color(0xFFFF7B72), fontSize: 12),
                  ),
                ),
              Expanded(
                child: visibleEntries.isEmpty && !_sftp.loading
                    ? const Center(
                        child: Text(
                          'No matching files',
                          style: TextStyle(color: Color(0xFF8B949E)),
                        ),
                      )
                    : ListView.separated(
                        itemCount: visibleEntries.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: Color(0xFF21262D)),
                        itemBuilder: (_, i) {
                          final entry = visibleEntries[i];
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              entry.isDirectory
                                  ? Icons.folder_rounded
                                  : Icons.insert_drive_file_outlined,
                              color: entry.isDirectory
                                  ? const Color(0xFFD29922)
                                  : const Color(0xFF8B949E),
                            ),
                            title: Text(
                              entry.name,
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                            ),
                            subtitle: Text(
                              entry.isDirectory
                                  ? 'Directory'
                                  : formatFileSize(entry.size),
                              style: const TextStyle(fontSize: 11, color: Color(0xFF8B949E)),
                            ),
                            onTap: entry.isDirectory
                                ? () => _sftp.listDirectory(entry.fullPath)
                                : () => _downloadFile(entry),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                switch (value) {
                                  case 'edit':
                                    _editRemoteFile(entry);
                                    break;
                                  case 'download':
                                    _downloadFile(entry);
                                    break;
                                  case 'rename':
                                    _renameEntry(entry);
                                    break;
                                  case 'move':
                                    _moveEntry(entry);
                                    break;
                                  case 'delete':
                                    _deleteEntry(entry);
                                    break;
                                }
                              },
                              itemBuilder: (_) => [
                                if (!entry.isDirectory) ...[
                                  const PopupMenuItem(value: 'edit', child: Text('Edit Text')),
                                  const PopupMenuItem(value: 'download', child: Text('Download')),
                                ],
                                const PopupMenuItem(value: 'rename', child: Text('Rename')),
                                const PopupMenuItem(value: 'move', child: Text('Move')),
                                const PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
