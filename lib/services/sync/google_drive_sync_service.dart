import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import 'sync_service.dart';

class GoogleDriveSyncService implements SyncService {
  GoogleDriveSyncService();

  static const _databaseFileName = 'asset_manager.db';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: <String>[
      drive.DriveApi.driveAppdataScope,
      drive.DriveApi.driveFileScope,
    ],
  );

  drive.DriveApi? _driveApi;
  String? _fileId;

  @override
  Future<void> initialize() async {
    if (kIsWeb) {
      throw UnsupportedError('Google Drive synchronization is not supported on the web.');
    }
    final account = await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn();
    if (account == null) {
      throw StateError('Google account sign-in is required to synchronize the database.');
    }
    final authHeaders = await account.authHeaders;
    final client = _GoogleAuthClient(authHeaders);
    _driveApi = drive.DriveApi(client);
    _fileId = await _lookupDatabaseFileId();
  }

  @override
  Future<void> syncDatabase(File databaseFile) async {
    final api = _driveApi;
    if (api == null) return;
    final fileId = _fileId ?? await _createDatabaseFile();
    final bytes = await databaseFile.readAsBytes();
    final media = drive.Media(Stream<List<int>>.value(bytes), bytes.length);
    final file = drive.File()
      ..name = _databaseFileName
      ..modifiedTime = DateTime.now().toUtc();
    await api.files.update(file, fileId, uploadMedia: media);
  }

  @override
  Future<File?> downloadLatestIfNeeded(DateTime localLastModified) async {
    final api = _driveApi;
    if (api == null) return null;
    final fileId = _fileId ?? await _lookupDatabaseFileId();
    if (fileId == null) {
      return null;
    }
    final drive.File metadata = await api.files.get(
      fileId,
      $fields: 'modifiedTime',
    ) as drive.File;
    final modifiedTime = metadata.modifiedTime?.toLocal();
    if (modifiedTime == null || !modifiedTime.isAfter(localLastModified)) {
      return null;
    }
    final drive.Media mediaStream = await api.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;
    final tempFile = await File('${(await Directory.systemTemp.createTemp()).path}/$_databaseFileName').create();
    final sink = tempFile.openWrite();
    await mediaStream.stream.pipe(sink);
    await sink.close();
    return tempFile;
  }

  Future<String?> _lookupDatabaseFileId() async {
    final api = _driveApi;
    if (api == null) return null;
    final list = await api.files.list(
      spaces: 'appDataFolder',
      q: "name='$_databaseFileName'",
      $fields: 'files(id, name)',
    );
    if (list.files == null || list.files!.isEmpty) {
      return null;
    }
    final file = list.files!.first;
    _fileId = file.id;
    return file.id;
  }

  Future<String> _createDatabaseFile() async {
    final api = _driveApi;
    if (api == null) {
      throw StateError('Drive API not initialized');
    }
    final file = drive.File()
      ..name = _databaseFileName
      ..parents = ['appDataFolder'];
    final created = await api.files.create(file);
    _fileId = created.id;
    return created.id!;
  }
}

class _GoogleAuthClient extends http.BaseClient {
  _GoogleAuthClient(this._headers) : _inner = http.Client();

  final Map<String, String> _headers;
  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
  }
}
