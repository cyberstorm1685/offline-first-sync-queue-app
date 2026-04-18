import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/note_model.dart';
import '../../../domain/repository.dart';
import '../../../services/sync_service.dart';

abstract class NoteEvent {}

class LoadNotes extends NoteEvent {}

class AddNote extends NoteEvent {
  final String title;
  final String content;
  AddNote(this.title, this.content);
}

class ToggleLike extends NoteEvent {
  final String id;
  ToggleLike(this.id);
}

class DeleteNote extends NoteEvent {
  final String id;
  DeleteNote(this.id);
}

class ClearAllData extends NoteEvent {}

abstract class NoteState {}

class NoteInitial extends NoteState {}

class NoteLoading extends NoteState {}

class NoteLoaded extends NoteState {
  final List<Note> notes;
  final int queueSize;
  NoteLoaded(this.notes, this.queueSize);
}

class NoteError extends NoteState {
  final String message;
  NoteError(this.message);
}

class NoteBloc extends Bloc<NoteEvent, NoteState> {
  final NoteRepository repository;
  final SyncService syncService;

  List<Note> _notes = [];
  int _queueSize = 0;
  StreamSubscription<int>? _queueSub;

  NoteBloc(this.repository, this.syncService) : super(NoteInitial()) {
    on<LoadNotes>(_onLoadNotes);
    on<AddNote>(_onAddNote);
    on<ToggleLike>(_onToggleLike);
    on<DeleteNote>(_onDeleteNote);
    on<ClearAllData>(_onClearAllData);

    _queueSub = syncService.queueSizeStream.listen((size) {
      print('BLOC: queue size stream -> $size');
      _queueSize = size;
      if (state is NoteLoaded) {
        emit(NoteLoaded(List.from(_notes), _queueSize));
      }
    });

    add(LoadNotes());
    syncService.startPeriodicSync();
  }

  Future<void> _onLoadNotes(LoadNotes event, Emitter<NoteState> emit) async {
    print('BLOC: LoadNotes');
    emit(NoteLoading());
    try {
      final notes = await repository.getNotes();
      _notes = notes;
      print('BLOC: loaded notes count=${_notes.length}');
      emit(NoteLoaded(List.from(_notes), _queueSize));
    } catch (e) {
      print('BLOC: load error -> $e');
      emit(NoteError(e.toString()));
    }
  }

  Future<void> _onAddNote(AddNote event, Emitter<NoteState> emit) async {
    print('BLOC: AddNote title=${event.title} content=${event.content}');
    final noteId = DateTime.now().microsecondsSinceEpoch.toString();
    final note = Note(
      id: noteId,
      title: event.title.trim(),
      content: event.content.trim(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await repository.addNote(note);

    _notes.removeWhere((n) => n.id == note.id);
    _notes.insert(0, note);
    print('BLOC: local notes count after add=${_notes.length}');
    emit(NoteLoaded(List.from(_notes), _queueSize));
  }

  Future<void> _onToggleLike(ToggleLike event, Emitter<NoteState> emit) async {
    print('BLOC: ToggleLike -> ${event.id}');
    await repository.toggleLike(event.id);

    final index = _notes.indexWhere((n) => n.id == event.id);
    if (index != -1) {
      _notes[index] = _notes[index].copyWith(isLiked: !_notes[index].isLiked);
      print('BLOC: note toggled locally -> ${_notes[index].id} liked=${_notes[index].isLiked}');
      emit(NoteLoaded(List.from(_notes), _queueSize));
    }
  }

  Future<void> _onDeleteNote(DeleteNote event, Emitter<NoteState> emit) async {
    print('BLOC: DeleteNote -> ${event.id}');
    await repository.deleteNote(event.id);
    _notes.removeWhere((n) => n.id == event.id);
    print('BLOC: local notes count after delete=${_notes.length}');
    emit(NoteLoaded(List.from(_notes), _queueSize));
  }

  Future<void> _onClearAllData(ClearAllData event, Emitter<NoteState> emit) async {
    print('BLOC: ClearAllData');
    await repository.clearAllData();
    _notes = [];
    _queueSize = 0;
    emit(NoteLoaded(List.from(_notes), _queueSize));
  }

  @override
  Future<void> close() async {
    print('BLOC: close');
    _queueSub?.cancel();
    await syncService.stopSync();
    return super.close();
  }
}