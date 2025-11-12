import 'package:cloud_firestore/cloud_firestore.dart';

enum DisputeStatus {
  open,
  inReview,
  waitingOnUser,
  resolved,
  closed,
}

enum DisputePriority {
  low,
  medium,
  high,
  urgent,
}

class DisputeModel {
  final String id;
  final String bookingId;
  final String reportedBy;
  final String reportedAgainst;
  final String title;
  final String description;
  final DisputeStatus status;
  final DisputePriority priority;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String? assignedTo;
  final List<DisputeNote> notes;
  final String? resolution;
  final String? resolvedBy;

  DisputeModel({
    required this.id,
    required this.bookingId,
    required this.reportedBy,
    required this.reportedAgainst,
    required this.title,
    required this.description,
    this.status = DisputeStatus.open,
    this.priority = DisputePriority.medium,
    required this.createdAt,
    this.resolvedAt,
    this.assignedTo,
    this.notes = const [],
    this.resolution,
    this.resolvedBy,
  });

  factory DisputeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DisputeModel(
      id: doc.id,
      bookingId: data['bookingId'] ?? '',
      reportedBy: data['reportedBy'] ?? '',
      reportedAgainst: data['reportedAgainst'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      status: DisputeStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => DisputeStatus.open,
      ),
      priority: DisputePriority.values.firstWhere(
        (e) => e.toString().split('.').last == data['priority'],
        orElse: () => DisputePriority.medium,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
      assignedTo: data['assignedTo'],
      notes: (data['notes'] as List?)
              ?.map((e) => DisputeNote.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      resolution: data['resolution'],
      resolvedBy: data['resolvedBy'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'bookingId': bookingId,
      'reportedBy': reportedBy,
      'reportedAgainst': reportedAgainst,
      'title': title,
      'description': description,
      'status': status.toString().split('.').last,
      'priority': priority.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'assignedTo': assignedTo,
      'notes': notes.map((e) => e.toMap()).toList(),
      'resolution': resolution,
      'resolvedBy': resolvedBy,
    };
  }
}

class DisputeNote {
  final String id;
  final String authorId;
  final String text;
  final DateTime timestamp;

  DisputeNote({
    required this.id,
    required this.authorId,
    required this.text,
    required this.timestamp,
  });

  factory DisputeNote.fromMap(Map<String, dynamic> map) {
    return DisputeNote(
      id: map['id'] ?? '',
      authorId: map['authorId'] ?? '',
      text: map['text'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'authorId': authorId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

