import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'download_notifications.dart';

enum DownloadTaskStatus {
  queued,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

// One file to fetch as part of a single or multi-file download task.
class DownloadFileSpec {
  const DownloadFileSpec({
    required this.url,
    required this.destinationPath,
    this.expectedBytes,
    this.headers,
  });

  final String url;
  final String destinationPath;
  final int? expectedBytes;
  final Map<String, String>? headers;
}

// Live snapshot of a managed download task for UI and notifications.
class DownloadTaskSnapshot {
  const DownloadTaskSnapshot({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.error,
  });

  final String id;
  final String title;
  final String subtitle;
  final DownloadTaskStatus status;
  final int receivedBytes;
  final int totalBytes;
  final String? error;

  bool get isActive =>
      status == DownloadTaskStatus.queued ||
      status == DownloadTaskStatus.downloading ||
      status == DownloadTaskStatus.paused;

  bool get isPaused => status == DownloadTaskStatus.paused;

  double? get progress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;

  DownloadTaskSnapshot copyWith({
    DownloadTaskStatus? status,
    int? receivedBytes,
    int? totalBytes,
    String? error,
    bool clearError = false,
  }) {
    return DownloadTaskSnapshot(
      id: id,
      title: title,
      subtitle: subtitle,
      status: status ?? this.status,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// Single app-wide download manager coordinating background-safe HTTP Range
// downloads, pause/resume/cancel, and persistent Android foreground notifications.
class KrithaDownloadManager {
  KrithaDownloadManager({
    required this._notifications,
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(minutes: 5),
             ),
           );

  final DownloadNotificationCoordinator _notifications;
  final Dio _dio;
  final Map<String, _ManagedDownloadHandle> _handles = {};
  final Map<String, DownloadTaskSnapshot> _snapshots = {};
  final StreamController<Map<String, DownloadTaskSnapshot>> _controller =
      StreamController<Map<String, DownloadTaskSnapshot>>.broadcast();

  Map<String, DownloadTaskSnapshot> get currentSnapshots =>
      Map.unmodifiable(_snapshots);

  DownloadTaskSnapshot? snapshotFor(String id) => _snapshots[id];

  Stream<Map<String, DownloadTaskSnapshot>> watchAll() async* {
    yield currentSnapshots;
    yield* _controller.stream;
  }

  Stream<DownloadTaskSnapshot?> watchTask(String id) async* {
    yield _snapshots[id];
    await for (final all in _controller.stream) {
      yield all[id];
    }
  }

  // Starts or attaches to a managed download of one or more URLs.
  Future<void> enqueueFiles({
    required String id,
    required String title,
    required String subtitle,
    required List<DownloadFileSpec> files,
    Future<void> Function()? onCompleted,
  }) {
    final existing = _handles[id];
    if (existing != null) {
      return existing.done;
    }

    final handle = _ManagedDownloadHandle(
      id: id,
      title: title,
      subtitle: subtitle,
      files: files,
      dio: _dio,
      notifications: _notifications,
      onCompleted: onCompleted,
      onSnapshot: _emitSnapshot,
      onFinished: () => _handles.remove(id),
    );
    _handles[id] = handle;
    handle.start();
    return handle.done;
  }

  // Tracks an external download (such as HubArtifactDownloader) in the unified
  // snapshot map so all downloads remain observable from one place.
  void reportExternalProgress({
    required String id,
    required String title,
    required String subtitle,
    required DownloadTaskStatus status,
    int receivedBytes = 0,
    int totalBytes = 0,
    String? error,
  }) {
    _emitSnapshot(
      DownloadTaskSnapshot(
        id: id,
        title: title,
        subtitle: subtitle,
        status: status,
        receivedBytes: receivedBytes,
        totalBytes: totalBytes,
        error: error,
      ),
    );
  }

  void pause(String id) => _handles[id]?.pause();

  void resume(String id) => _handles[id]?.resume();

  void cancel(String id) => _handles[id]?.cancel();

  void clearTerminalTask(String id) {
    if (_handles.containsKey(id)) return;
    if (_snapshots.remove(id) != null && !_controller.isClosed) {
      _controller.add(currentSnapshots);
    }
  }

  void _emitSnapshot(DownloadTaskSnapshot snapshot) {
    _snapshots[snapshot.id] = snapshot;
    if (!_controller.isClosed) {
      _controller.add(currentSnapshots);
    }
  }

  Future<void> dispose() async {
    for (final handle in _handles.values.toList()) {
      handle.cancel();
    }
    _handles.clear();
    await _controller.close();
  }

  static String formatError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'Download timed out. Check your connection and retry.',
        DioExceptionType.connectionError =>
          'Network connection unavailable.',
        DioExceptionType.cancel => 'Download cancelled.',
        DioExceptionType.badResponse when status != null =>
          'Download failed (HTTP $status).',
        _ => 'Network error while transferring files.',
      };
    }
    if (error is FileSystemException) {
      return error.message;
    }
    final text = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length > 120 ? '${text.substring(0, 117)}...' : text;
  }
}

class _ManagedDownloadHandle {
  _ManagedDownloadHandle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.files,
    required this.dio,
    required this.notifications,
    required this.onSnapshot,
    required this.onFinished,
    this.onCompleted,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<DownloadFileSpec> files;
  final Dio dio;
  final DownloadNotificationCoordinator notifications;
  final Future<void> Function()? onCompleted;
  final void Function(DownloadTaskSnapshot snapshot) onSnapshot;
  final void Function() onFinished;

  final Completer<void> _completer = Completer<void>();
  CancelToken? _activeToken;
  Completer<void>? _resumeCompleter;
  bool _paused = false;
  bool _cancelled = false;
  late DownloadTaskSnapshot _snapshot;

  Future<void> get done => _completer.future;

  void start() {
    final initialTotal = files.fold<int>(
      0,
      (sum, f) => sum + (f.expectedBytes ?? 0),
    );
    _snapshot = DownloadTaskSnapshot(
      id: id,
      title: title,
      subtitle: subtitle,
      status: DownloadTaskStatus.downloading,
      totalBytes: initialTotal,
    );
    onSnapshot(_snapshot);
    unawaited(_run());
  }

  void pause() {
    if (_paused || _cancelled || _completer.isCompleted) return;
    _paused = true;
    _activeToken?.cancel('paused');
    _snapshot = _snapshot.copyWith(status: DownloadTaskStatus.paused);
    onSnapshot(_snapshot);
    unawaited(notifications.markPaused(id));
  }

  void resume() {
    if (!_paused || _cancelled || _completer.isCompleted) return;
    _paused = false;
    _snapshot = _snapshot.copyWith(status: DownloadTaskStatus.downloading);
    onSnapshot(_snapshot);
    unawaited(notifications.markResumed(id));
    final pending = _resumeCompleter;
    _resumeCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }

  void cancel() {
    if (_cancelled || _completer.isCompleted) return;
    _cancelled = true;
    _paused = false;
    _activeToken?.cancel('cancelled');
    final pending = _resumeCompleter;
    _resumeCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }

  Future<void> _run() async {
    await notifications.register(
      DownloadNotification(
        id: id,
        modelName: title,
        fileName: subtitle,
        route: id.contains('embedding') ? '/settings/local-assistant' : null,
        receivedBytes: _snapshot.receivedBytes,
        totalBytes: _snapshot.totalBytes,
      ),
      onPause: pause,
      onResume: resume,
      onCancel: cancel,
    );

    final completedBytesByFile = List<int>.filled(files.length, 0);
    final totalBytesByFile = [
      for (final file in files) file.expectedBytes ?? 0,
    ];

    void publishProgress() {
      final received = completedBytesByFile.fold<int>(0, (s, v) => s + v);
      final total = totalBytesByFile.fold<int>(0, (s, v) => s + v);
      _snapshot = _snapshot.copyWith(
        status: _paused
            ? DownloadTaskStatus.paused
            : DownloadTaskStatus.downloading,
        receivedBytes: received,
        totalBytes: total,
      );
      onSnapshot(_snapshot);
      unawaited(
        notifications.updateProgress(
          id,
          receivedBytes: received,
          totalBytes: total,
        ),
      );
    }

    try {
      for (var i = 0; i < files.length; i++) {
        await _downloadSingleFile(
          index: i,
          spec: files[i],
          onFileProgress: (received, total) {
            completedBytesByFile[i] = received;
            if (total > 0) totalBytesByFile[i] = total;
            publishProgress();
          },
        );
      }

      if (onCompleted != null) {
        await onCompleted!();
      }
      _snapshot = _snapshot.copyWith(
        status: DownloadTaskStatus.completed,
        receivedBytes: _snapshot.totalBytes > 0
            ? _snapshot.totalBytes
            : _snapshot.receivedBytes,
      );
      onSnapshot(_snapshot);
      await notifications.complete(id);
      if (!_completer.isCompleted) _completer.complete();
    } on Object catch (error, stackTrace) {
      await notifications.complete(id);
      if (_cancelled) {
        await _cleanupPartFiles();
        _snapshot = _snapshot.copyWith(
          status: DownloadTaskStatus.cancelled,
          clearError: true,
        );
        onSnapshot(_snapshot);
        if (!_completer.isCompleted) {
          _completer.completeError(const _DownloadCancelled(), stackTrace);
        }
      } else {
        final message = KrithaDownloadManager.formatError(error);
        _snapshot = _snapshot.copyWith(
          status: DownloadTaskStatus.failed,
          error: message,
        );
        onSnapshot(_snapshot);
        if (!_completer.isCompleted) {
          _completer.completeError(error, stackTrace);
        }
      }
    } finally {
      onFinished();
    }
  }

  Future<void> _downloadSingleFile({
    required int index,
    required DownloadFileSpec spec,
    required void Function(int received, int total) onFileProgress,
  }) async {
    final finalFile = File(spec.destinationPath);
    final partFile = File('${spec.destinationPath}.part');
    await finalFile.parent.create(recursive: true);

    while (true) {
      if (_cancelled) throw const _DownloadCancelled();
      if (_paused) {
        final waiter = Completer<void>();
        _resumeCompleter = waiter;
        await waiter.future;
        continue;
      }

      final offset = await partFile.exists() ? await partFile.length() : 0;
      final token = CancelToken();
      _activeToken = token;

      try {
        final headers = <String, dynamic>{
          if (spec.headers != null) ...spec.headers!,
          if (offset > 0) 'range': 'bytes=$offset-',
        };
        final response = await dio.get<ResponseBody>(
          spec.url,
          cancelToken: token,
          options: Options(
            responseType: ResponseType.stream,
            headers: headers.isEmpty ? null : headers,
          ),
        );
        final statusCode = response.statusCode ?? 200;
        final isPartial = statusCode == 206 && offset > 0;
        if (!isPartial && offset > 0) {
          await partFile.writeAsBytes(const []);
        }
        final startOffset = isPartial ? offset : 0;
        final contentLength = int.tryParse(
          response.headers.value(Headers.contentLengthHeader) ?? '',
        );
        final totalBytes = contentLength != null && contentLength > 0
            ? startOffset + contentLength
            : (spec.expectedBytes ?? 0);

        final sink = await partFile.open(mode: FileMode.append);
        var written = 0;
        try {
          final body = response.data;
          if (body == null) {
            throw const FileSystemException('Empty download response stream.');
          }
          await for (final chunk in body.stream) {
            if (_cancelled || _paused) break;
            await sink.writeFrom(chunk);
            written += chunk.length;
            onFileProgress(startOffset + written, totalBytes);
          }
        } finally {
          await sink.close();
        }

        if (_cancelled) throw const _DownloadCancelled();
        if (_paused) continue;

        await partFile.rename(finalFile.path);
        return;
      } on DioException catch (error) {
        if (error.type == DioExceptionType.cancel && (_paused || _cancelled)) {
          continue;
        }
        rethrow;
      } finally {
        if (identical(_activeToken, token)) {
          _activeToken = null;
        }
      }
    }
  }

  Future<void> _cleanupPartFiles() async {
    for (final spec in files) {
      final part = File('${spec.destinationPath}.part');
      if (await part.exists()) {
        await part.delete();
      }
    }
  }
}

class _DownloadCancelled implements Exception {
  const _DownloadCancelled();

  @override
  String toString() => 'Download cancelled.';
}

final downloadManagerProvider = Provider<KrithaDownloadManager>((ref) {
  final notifications = ref.watch(downloadNotificationCoordinatorProvider);
  final manager = KrithaDownloadManager(notifications: notifications);
  ref.onDispose(() => unawaited(manager.dispose()));
  return manager;
});

final activeDownloadsProvider =
    StreamProvider<Map<String, DownloadTaskSnapshot>>((ref) {
      return ref.watch(downloadManagerProvider).watchAll();
    });

final downloadTaskProvider = StreamProvider.family<DownloadTaskSnapshot?, String>(
  (ref, id) {
    return ref.watch(downloadManagerProvider).watchTask(id);
  },
);
