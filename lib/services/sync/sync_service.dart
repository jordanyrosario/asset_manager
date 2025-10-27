import 'dart:io';

abstract class SyncService {
  Future<void> initialize();

  Future<void> syncDatabase(File databaseFile);

  Future<File?> downloadLatestIfNeeded(DateTime localLastModified);
}
