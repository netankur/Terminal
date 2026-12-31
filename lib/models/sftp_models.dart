enum TransferDirection { upload, download }

enum TransferStatus { inProgress, completed, cancelled, failed }

class SftpEntry {
  final String name;
  final String fullPath;
  final bool isDirectory;
  final bool isSymlink;
  final int size;
  final DateTime? modifiedAt;
  final String permissions;

  const SftpEntry({
    required this.name,
    required this.fullPath,
    required this.isDirectory,
    this.isSymlink = false,
    this.size = 0,
    this.modifiedAt,
    this.permissions = '',
  });
}

class TransferTask {
  final String id;
  final String fileName;
  final String localPath;
  final String remotePath;
  final TransferDirection direction;
  int transferredBytes;
  int totalBytes;
  TransferStatus status;
  String? errorMessage;
  bool isCancelled;

  TransferTask({
    required this.id,
    required this.fileName,
    required this.localPath,
    required this.remotePath,
    required this.direction,
    this.transferredBytes = 0,
    this.totalBytes = 0,
    this.status = TransferStatus.inProgress,
    this.errorMessage,
    this.isCancelled = false,
  });

  double get progress {
    if (totalBytes <= 0) return 0.0;
    return (transferredBytes / totalBytes).clamp(0.0, 1.0);
  }
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}
