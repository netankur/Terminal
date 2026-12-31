import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../models/sftp_models.dart';

class SftpService extends ChangeNotifier {
  SftpClient? _sftp;
  String _currentPath = '/';
  List<SftpEntry> _entries = [];
  bool _loading = false;
  String? _error;
  final List<TransferTask> _transfers = [];

  SftpClient? get client => _sftp;
  bool get isConnected => _sftp != null;
  String get currentPath => _currentPath;
  List<SftpEntry> get entries => List.unmodifiable(_entries);
  bool get loading => _loading;
  String? get error => _error;
  List<TransferTask> get transfers => List.unmodifiable(_transfers);

  Future<void> attachClient(SSHClient sshClient) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _sftp = await sshClient.sftp();
      final home = await _sftp!.absolute('.');
      _currentPath = home.isEmpty ? '/' : home;
      await listDirectory(_currentPath);
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  void detach() {
    _sftp?.close();
    _sftp = null;
    _entries = [];
    _currentPath = '/';
    _error = null;
    _loading = false;
    notifyListeners();
  }

  Future<void> listDirectory(String path) async {
    if (_sftp == null) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final normalized = path.isEmpty ? '/' : path;
      final items = await _sftp!.listdir(normalized);
      final parsed = <SftpEntry>[];
      for (final item in items) {
        if (item.filename == '.' || item.filename == '..') continue;
        final isDir = item.attr.isDirectory;
        final isLink = item.attr.isSymbolicLink;
        final fullPath = normalized == '/'
            ? '/${item.filename}'
            : '$normalized/${item.filename}';
        final modTime = item.attr.modifyTime != null
            ? DateTime.fromMillisecondsSinceEpoch(item.attr.modifyTime! * 1000)
            : null;
        parsed.add(
          SftpEntry(
            name: item.filename,
            fullPath: fullPath,
            isDirectory: isDir,
            isSymlink: isLink,
            size: item.attr.size ?? 0,
            modifiedAt: modTime,
            permissions: item.attr.mode?.toString() ?? '',
          ),
        );
      }

      parsed.sort((a, b) {
        if (a.isDirectory != b.isDirectory) {
          return a.isDirectory ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

      _currentPath = normalized;
      _entries = parsed;
      _loading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> goUp() async {
    if (_currentPath == '/' || _currentPath.isEmpty) return;
    final parent = p.posix.dirname(_currentPath);
    await listDirectory(parent.isEmpty ? '/' : parent);
  }

  Future<void> createDirectory(String name) async {
    if (_sftp == null || name.trim().isEmpty) return;
    final fullPath = _currentPath == '/'
        ? '/${name.trim()}'
        : '$_currentPath/${name.trim()}';
    await _sftp!.mkdir(fullPath);
    await listDirectory(_currentPath);
  }

  Future<void> renameEntry(String oldPath, String newName) async {
    if (_sftp == null || newName.trim().isEmpty) return;
    final dir = p.posix.dirname(oldPath);
    final newPath = dir == '/' ? '/${newName.trim()}' : '$dir/${newName.trim()}';
    await _sftp!.rename(oldPath, newPath);
    await listDirectory(_currentPath);
  }

  Future<void> moveEntry(String oldPath, String targetPath) async {
    if (_sftp == null || targetPath.trim().isEmpty) return;
    await _sftp!.rename(oldPath, targetPath.trim());
    await listDirectory(_currentPath);
  }

  Future<void> deleteEntry(SftpEntry entry) async {
    if (_sftp == null) return;
    if (entry.isDirectory) {
      await _sftp!.rmdir(entry.fullPath);
    } else {
      await _sftp!.remove(entry.fullPath);
    }
    await listDirectory(_currentPath);
  }

  Future<String> readTextFile(String remotePath) async {
    final sftp = _sftp;
    if (sftp == null) throw StateError('SFTP is not connected');
    final file = await sftp.open(remotePath, mode: SftpFileOpenMode.read);
    try {
      final bytes = await file.readBytes();
      return utf8.decode(bytes, allowMalformed: true);
    } finally {
      await file.close();
    }
  }

  Future<void> writeTextFile(String remotePath, String content) async {
    final sftp = _sftp;
    if (sftp == null) throw StateError('SFTP is not connected');
    final file = await sftp.open(
      remotePath,
      mode: SftpFileOpenMode.create |
          SftpFileOpenMode.write |
          SftpFileOpenMode.truncate,
    );
    try {
      await file.writeBytes(Uint8List.fromList(utf8.encode(content)));
    } finally {
      await file.close();
    }
    await listDirectory(_currentPath);
  }

  void cancelTransfer(String transferId) {
    final idx = _transfers.indexWhere((t) => t.id == transferId);
    if (idx >= 0) {
      _transfers[idx].isCancelled = true;
      _transfers[idx].status = TransferStatus.cancelled;
      notifyListeners();
    }
  }

  void clearFinishedTransfers() {
    _transfers.removeWhere((t) => t.status != TransferStatus.inProgress);
    notifyListeners();
  }

  Future<TransferTask> uploadFile(File localFile, {String? remoteDir}) async {
    final sftp = _sftp;
    if (sftp == null) throw StateError('SFTP is not connected');

    final fileName = p.basename(localFile.path);
    final dir = remoteDir ?? _currentPath;
    final remotePath = dir == '/' ? '/$fileName' : '$dir/$fileName';
    final totalSize = await localFile.length();

    final task = TransferTask(
      id: const Uuid().v4(),
      fileName: fileName,
      localPath: localFile.path,
      remotePath: remotePath,
      direction: TransferDirection.upload,
      totalBytes: totalSize,
    );
    _transfers.insert(0, task);
    notifyListeners();

    SftpFile? remoteFile;
    try {
      remoteFile = await sftp.open(
        remotePath,
        mode: SftpFileOpenMode.create |
            SftpFileOpenMode.write |
            SftpFileOpenMode.truncate,
      );

      final raf = await localFile.open();
      try {
        const chunkSize = 64 * 1024;
        var offset = 0;
        while (offset < totalSize) {
          if (task.isCancelled) {
            throw Exception('Transfer cancelled');
          }
          final remaining = totalSize - offset;
          final bytes = await raf.read(remaining < chunkSize ? remaining : chunkSize);
          if (bytes.isEmpty) break;
          await remoteFile.writeBytes(Uint8List.fromList(bytes), offset: offset);
          offset += bytes.length;
          task.transferredBytes = offset;
          notifyListeners();
        }
      } finally {
        await raf.close();
      }

      task.status = TransferStatus.completed;
      notifyListeners();
      await listDirectory(_currentPath);
    } catch (e) {
      if (task.isCancelled) {
        task.status = TransferStatus.cancelled;
      } else {
        task.status = TransferStatus.failed;
        task.errorMessage = e.toString();
      }
      notifyListeners();
    } finally {
      await remoteFile?.close();
    }

    return task;
  }

  Future<TransferTask> downloadFile(
    SftpEntry entry,
    String localDirectory,
  ) async {
    final sftp = _sftp;
    if (sftp == null) throw StateError('SFTP is not connected');

    final localPath = p.join(localDirectory, entry.name);
    final task = TransferTask(
      id: const Uuid().v4(),
      fileName: entry.name,
      localPath: localPath,
      remotePath: entry.fullPath,
      direction: TransferDirection.download,
      totalBytes: entry.size,
    );
    _transfers.insert(0, task);
    notifyListeners();

    SftpFile? remoteFile;
    IOSink? sink;
    try {
      remoteFile = await sftp.open(entry.fullPath, mode: SftpFileOpenMode.read);
      final outFile = File(localPath);
      sink = outFile.openWrite();

      await for (final chunk in remoteFile.read()) {
        if (task.isCancelled) {
          throw Exception('Transfer cancelled');
        }
        sink.add(chunk);
        task.transferredBytes += chunk.length;
        notifyListeners();
      }
      await sink.flush();
      task.status = TransferStatus.completed;
      notifyListeners();
    } catch (e) {
      if (task.isCancelled) {
        task.status = TransferStatus.cancelled;
      } else {
        task.status = TransferStatus.failed;
        task.errorMessage = e.toString();
      }
      notifyListeners();
    } finally {
      await sink?.close();
      await remoteFile?.close();
    }

    return task;
  }
}
