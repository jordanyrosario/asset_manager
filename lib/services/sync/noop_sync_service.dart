import 'dart:io';

import 'sync_service.dart';

class NoopSyncService implements SyncService {
  const NoopSyncService();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> syncDatabase(File databaseFile) async {}

  @override
  Future<File?> downloadLatestIfNeeded(DateTime localLastModified) async => null;
}
