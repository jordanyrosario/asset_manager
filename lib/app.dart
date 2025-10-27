import 'package:flutter/material.dart';

import 'ui/home/home_screen.dart';
import 'services/asset_service.dart';
import 'data/repositories/asset_repository.dart';
import 'data/datasources/asset_database.dart';
import 'services/sync/google_drive_sync_service.dart';
import 'services/sync/noop_sync_service.dart';
import 'services/sync/sync_service.dart';

class AssetManagerApp extends StatefulWidget {
  const AssetManagerApp({super.key});

  @override
  State<AssetManagerApp> createState() => _AssetManagerAppState();
}

class _AssetManagerAppState extends State<AssetManagerApp> {
  late final AssetService _assetService;
  SyncService? _syncService;
  bool _initialized = false;
  Object? _fatalError;
  String? _syncWarning;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final database = AssetDatabase();
      final repository = AssetRepository(database: database);
      await repository.initialize();
      SyncService syncService;
      String? warning;
      try {
        syncService = GoogleDriveSyncService();
        await syncService.initialize();
      } catch (error) {
        syncService = const NoopSyncService();
        await syncService.initialize();
        warning = 'Cloud synchronization unavailable: $error';
      }
      final latestLocal = await repository.getLatestModified();
      final replacement = await syncService.downloadLatestIfNeeded(latestLocal);
      if (replacement != null) {
        await repository.replaceDatabaseFile(replacement);
      }
      await repository.syncWithCloud(syncService);
      setState(() {
        _assetService = AssetService(
          repository: repository,
          syncService: syncService,
        );
        _syncService = syncService is NoopSyncService ? null : syncService;
        _syncWarning = warning;
        _initialized = true;
        _fatalError = null;
      });
    } catch (error) {
      setState(() {
        _fatalError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorSchemeSeed: Colors.blueGrey,
      brightness: Brightness.light,
      useMaterial3: true,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );

    return MaterialApp(
      title: 'Telephone Asset Manager',
      theme: theme,
      home: Builder(
        builder: (context) {
          if (_fatalError != null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Telephone Asset Manager')),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Failed to initialize application.\n\n$_fatalError',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            );
          }
          if (!_initialized) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return HomeScreen(
            assetService: _assetService,
            syncService: _syncService,
            syncWarning: _syncWarning,
          );
        },
      ),
    );
  }
}
