import 'package:http/http.dart' as http;
import '../data/local/hive_service.dart';
import '../data/models/note_model.dart';
import '../data/models/queue_item.dart';
import '../data/remote/api_service.dart';

abstract class NoteRepository {
  Future<List<Note>> getNotes();
  Future<void> addNote(Note note);
  Future<void> toggleLike(String id);
  Future<void> deleteNote(String id);
  Future<void> clearAllData();
  Future<List<QueueItem>> getPendingQueue();
  Future<int> getQueueSize();
}

class NoteRepositoryImpl implements NoteRepository {
  final HiveService _hiveService;
  final ApiService _apiService;

  NoteRepositoryImpl(this._hiveService, this._apiService);

  @override
  Future<List<Note>> getNotes() async {
    print('REPO: getNotes start');
    final cachedNotes = _hiveService.getAllNotes();
    print('REPO: cached notes count=${cachedNotes.length}');
    _refreshNotes();
    return cachedNotes;
  }

  @override
  Future<void> addNote(Note note) async {
    print('REPO: addNote -> ${note.id} title=${note.title}');
    await _hiveService.saveNote(note);

    final existingQueue = await _hiveService.getQueue();
    final exists = existingQueue.any((q) => q.idempotencyKey == 'create_${note.id}');
    if (exists) {
      print('REPO: queue already has create_${note.id}, skip');
      return;
    }

    final queueItem = QueueItem(
      idempotencyKey: 'create_${note.id}',
      action: QueueAction.create,
      note: note,
      createdAt: DateTime.now(),
    );

    await _hiveService.addToQueue(queueItem);
    print('REPO: queued create -> key=${queueItem.idempotencyKey}');
  }

  @override
  Future<void> toggleLike(String id) async {
    print('REPO: toggleLike -> $id');
    final note = _hiveService.getNote(id);
    if (note == null) {
      print('REPO: toggleLike note not found');
      return;
    }

    final updatedNote = note.copyWith(
      isLiked: !note.isLiked,
      updatedAt: DateTime.now(),
    );

    await _hiveService.saveNote(updatedNote);

    final action = updatedNote.isLiked ? QueueAction.like : QueueAction.unlike;
    final queueItem = QueueItem(
      idempotencyKey: '${action.name}_$id',
      action: action,
      note: updatedNote,
      createdAt: DateTime.now(),
    );

    await _hiveService.addToQueue(queueItem);
    print('REPO: queued like toggle -> key=${queueItem.idempotencyKey}');
  }

  @override
  Future<void> deleteNote(String id) async {
    print('REPO: deleteNote -> $id');
    await _hiveService.deleteNote(id);
  }

  @override
  Future<void> clearAllData() async {
    print('REPO: clearAllData');
    await _hiveService.clearAllData();
  }

  @override
  Future<List<QueueItem>> getPendingQueue() async {
    print('REPO: getPendingQueue');
    return _hiveService.getQueue();
  }

  @override
  Future<int> getQueueSize() async {
    return _hiveService.getQueueSize();
  }

  Future<void> _refreshNotes() async {
    print('REPO: refresh start');
    try {
      final remoteNotes = await _apiService.fetchNotes();
      for (final note in remoteNotes) {
        await _hiveService.saveNote(note);
      }
      print('REPO: refresh success -> ${remoteNotes.length} notes');
    } catch (e) {
      print('REPO: refresh failed -> $e');
    }
  }

  Future<bool> _isOnline() async {
    try {
      final response = await http
          .head(Uri.parse('https://www.google.com'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}