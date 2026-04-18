import 'package:hive_flutter/hive_flutter.dart';
import '../models/note_model.dart';
import '../models/queue_item.dart';

class HiveService {
  static const String notesBoxName = 'notes';
  static const String queueBoxName = 'queue';

  late Box<dynamic> notesBox;
  late Box<dynamic> queueBox;

  Future<void> init() async {
    print('HIVE: init start');
    await Hive.initFlutter();
    notesBox = await Hive.openBox(notesBoxName);
    queueBox = await Hive.openBox(queueBoxName);
    print('HIVE: boxes opened -> notes=${notesBox.length}, queue=${queueBox.length}');
  }

  Future<void> saveNote(Note note) async {
    print('HIVE: saveNote -> ${note.id} | ${note.title}');
    await notesBox.put(note.id, note.toJson());
    print('HIVE: notesBox size=${notesBox.length}');
  }

  Note? getNote(String id) {
    final data = notesBox.get(id);
    print('HIVE: getNote($id) -> ${data.runtimeType}');
    if (data == null) return null;
    return Note.fromJson(data);
  }

  List<Note> getAllNotes() {
    print('HIVE: getAllNotes start | raw count=${notesBox.length}');
    final map = <String, Note>{};

    for (final key in notesBox.keys) {
      final value = notesBox.get(key);
      if (value != null) {
        final note = Note.fromJson(value);
        map[note.id] = note;
        print('HIVE: read note -> key=$key id=${note.id} title=${note.title}');
      }
    }

    final result = map.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    print('HIVE: getAllNotes result count=${result.length}');
    return result;
  }

  Future<void> deleteNote(String id) async {
    print('HIVE: deleteNote -> $id');
    await notesBox.delete(id);
    print('HIVE: notesBox size=${notesBox.length}');
  }

  Future<void> addToQueue(QueueItem item) async {
    print('HIVE: addToQueue -> key=${item.idempotencyKey} action=${item.action} retry=${item.retryCount}');
    await queueBox.put(item.idempotencyKey, item.toJson());
    print('HIVE: queueBox size=${queueBox.length}');
  }

  List<QueueItem> getQueue() {
    print('HIVE: getQueue start | raw count=${queueBox.length}');
    final map = <String, QueueItem>{};

    for (final key in queueBox.keys) {
      final value = queueBox.get(key);
      if (value != null) {
        final item = QueueItem.fromJson(value);
        map[item.idempotencyKey] = item;
        print('HIVE: read queue -> key=$key action=${item.action} retry=${item.retryCount}');
      }
    }

    final result = map.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    print('HIVE: getQueue result count=${result.length}');
    return result;
  }

  Future<void> removeFromQueue(String idempotencyKey) async {
    print('HIVE: removeFromQueue -> $idempotencyKey');
    await queueBox.delete(idempotencyKey);
    print('HIVE: queueBox size=${queueBox.length}');
  }

  int getQueueSize() => queueBox.length;

  Future<void> clearQueue() async {
    print('HIVE: clearQueue');
    await queueBox.clear();
  }

  Future<void> clearAllData() async {
    print('HIVE: clearAllData');
    await notesBox.clear();
    await queueBox.clear();
    print('HIVE: all data cleared');
  }

  Future<void> close() async {
    await notesBox.close();
    await queueBox.close();
  }

  Future<void> replaceNoteId(String oldId, Note updatedNote) async {
    print('HIVE: replaceNoteId old=$oldId new=${updatedNote.id}');
    await notesBox.delete(oldId);
    await notesBox.put(updatedNote.id, updatedNote.toJson());
    print('HIVE: replaceNoteId done -> notesBox size=${notesBox.length}');
  }
}