import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/note_model.dart';
import '../bloc/note_bloc.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline-First Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () {
              print('UI: clear all pressed');
              context.read<NoteBloc>().add(ClearAllData());
            },
          ),
          BlocBuilder<NoteBloc, NoteState>(
            builder: (context, state) {
              final count = state is NoteLoaded ? state.queueSize : 0;
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.sync),
                    if (count > 0)
                      Positioned(
                        right: 0,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '$count',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  onChanged: (v) => print('UI: title typing -> $v'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contentController,
                  decoration: const InputDecoration(labelText: 'Content'),
                  maxLines: 3,
                  onChanged: (v) => print('UI: content typing -> $v'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _addNote,
                  child: const Text('Add Note (Works Offline)'),
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<NoteBloc, NoteState>(
              builder: (context, state) {
                if (state is NoteLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is NoteError) {
                  return Center(child: Text('Error: ${state.message}'));
                }
                if (state is NoteLoaded) {
                  print('UI: building list count=${state.notes.length}');
                  return ListView.builder(
                    itemCount: state.notes.length,
                    itemBuilder: (context, index) {
                      final note = state.notes[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: ListTile(
                          title: Text(note.title),
                          subtitle: Text(note.content),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  note.isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: note.isLiked ? Colors.red : null,
                                ),
                                onPressed: () {
                                  print('UI: like pressed -> ${note.id}');
                                  context.read<NoteBloc>().add(ToggleLike(note.id));
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  print('UI: delete pressed -> ${note.id}');
                                  context.read<NoteBloc>().add(DeleteNote(note.id));
                                },
                              ),
                            ],
                          ),
                          onTap: () => _showNoteDetails(note),
                        ),
                      );
                    },
                  );
                }
                return const Center(child: Text('No notes yet'));
              },
            ),
          ),
        ],
      ),
    );
  }

  void _addNote() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    print('UI: add pressed title=$title content=$content');

    if (title.isEmpty || content.isEmpty) return;

    context.read<NoteBloc>().add(AddNote(title, content));

    _titleController.clear();
    _contentController.clear();
  }

  void _showNoteDetails(Note note) {
    print('UI: show details -> ${note.id}');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note.title),
        content: Text(note.content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}