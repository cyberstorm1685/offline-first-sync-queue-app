import 'note_model.dart';

enum QueueAction { create, update, like, unlike }

class QueueItem {
  final String idempotencyKey;
  final QueueAction action;
  final Note note;
  final int retryCount;
  final DateTime createdAt;

  const QueueItem({
    required this.idempotencyKey,
    required this.action,
    required this.note,
    this.retryCount = 0,
    required this.createdAt,
  });

  QueueItem copyWith({
    String? idempotencyKey,
    QueueAction? action,
    Note? note,
    int? retryCount,
    DateTime? createdAt,
  }) {
    return QueueItem(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      action: action ?? this.action,
      note: note ?? this.note,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idempotencyKey': idempotencyKey,
      'action': action.name,
      'note': note.toJson(),
      'retryCount': retryCount,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory QueueItem.fromJson(dynamic json) {
    final map = Map<String, dynamic>.from(json as Map);
    return QueueItem(
      idempotencyKey: map['idempotencyKey'] as String,
      action: QueueAction.values.firstWhere((e) => e.name == map['action']),
      note: Note.fromJson(map['note']),
      retryCount: (map['retryCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}