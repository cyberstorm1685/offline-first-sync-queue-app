import 'dart:async';
import '../data/local/hive_service.dart';
import '../data/models/queue_item.dart';
import '../data/remote/api_service.dart';
import '../domain/repository.dart';

class SyncService {
  final NoteRepository _repository;
  final HiveService _hiveService;
  final ApiService _apiService;

  Timer? _syncTimer;
  final _syncController = StreamController<int>.broadcast();

  SyncService(this._repository, this._hiveService, this._apiService);

  Future<void> startPeriodicSync() async {
    if (_syncTimer != null) return;
    print('SYNC: periodic sync started');
    _syncTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _performSync();
    });
  }

  Future<void> stopSync() async {
    print('SYNC: stopSync');
    _syncTimer?.cancel();
    _syncTimer = null;
    if (!_syncController.isClosed) {
      await _syncController.close();
    }
  }

  Future<void> _performSync() async {
    print('SYNC: performSync start');
    final queue = await _repository.getPendingQueue();
    print('SYNC: queue count=${queue.length}');

    if (queue.isEmpty) {
      _syncController.add(_hiveService.getQueueSize());
      return;
    }

    for (final item in queue) {
      print('SYNC: processing key=${item.idempotencyKey} action=${item.action} retry=${item.retryCount}');
      try {
        await _processQueueItem(item);
        await _hiveService.removeFromQueue(item.idempotencyKey);
        print('SYNC: success -> ${item.idempotencyKey}');
      } catch (e) {
        print('SYNC: failed -> ${item.idempotencyKey} error=$e');
      }
    }

    _syncController.add(_hiveService.getQueueSize());
    print('SYNC: queue size after sync=${_hiveService.getQueueSize()}');
  }

  Future<void> _processQueueItem(QueueItem item) async {
    switch (item.action) {
      case QueueAction.create:
        final remoteId = await _apiService.createNote(item.note);
        print('SYNC: server id returned=$remoteId for local=${item.note.id}');
        final syncedNote = item.note.copyWith(id: remoteId, updatedAt: DateTime.now());
        await _hiveService.replaceNoteId(item.note.id, syncedNote);
        break;
      case QueueAction.like:
      case QueueAction.unlike:
        await _apiService.toggleLike(item.note.id, item.note.isLiked);
        break;
      case QueueAction.update:
        print('SYNC: update not implemented');
        break;
    }
  }

  Stream<int> get queueSizeStream => _syncController.stream;
}