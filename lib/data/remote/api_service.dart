import 'dart:math';
import '../models/note_model.dart';

class ApiService {
  static bool shouldFail = false;

  Future<List<Note>> fetchNotes() async {
    print('API: fetchNotes start fail=$shouldFail');
    await Future.delayed(const Duration(milliseconds: 500));

    if (shouldFail) {
      print('API: fetchNotes simulated fail');
      throw Exception('Simulated fetch failure');
    }

    final notes = [
      Note(
        id: 'server_1',
        title: 'Sample Note From Server',
        content: 'This is a sample note from server',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ];

    print('API: fetchNotes success count=${notes.length}');
    return notes;
  }

  Future<String> createNote(Note note) async {
    print('API: createNote start -> localId=${note.id} fail=$shouldFail');
    await Future.delayed(const Duration(milliseconds: 700));

    if (shouldFail) {
      print('API: createNote simulated fail');
      throw Exception('Simulated create failure');
    }

    final serverId = 'server_${Random().nextInt(10000)}';
    print('API: createNote success -> $serverId');
    return serverId;
  }

  Future<void> toggleLike(String id, bool isLiked) async {
    print('API: toggleLike start -> $id = $isLiked fail=$shouldFail');
    await Future.delayed(const Duration(milliseconds: 500));

    if (shouldFail) {
      print('API: toggleLike simulated fail');
      throw Exception('Simulated like failure');
    }

    print('API: toggleLike success');
  }
}