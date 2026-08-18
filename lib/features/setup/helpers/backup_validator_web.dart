/// Web backup validator (file-system backups not supported on Web).
Future<bool> validateBackupFile(String path) async {
  return false;
}
