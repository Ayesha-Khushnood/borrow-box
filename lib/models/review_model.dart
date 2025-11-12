import 'package:cloud_firestore/cloud_firestore.dart';

enum ReviewType {
  borrowerToOwner,
  ownerToBorrower,
  borrowerToItem,
}

enum ReviewStatus {
  active,
  hidden,
  reported,
}

class ReviewModel {
  final String id;
  final String bookingId;
  final String itemId;
  final String reviewerId;
  final String revieweeId; // Owner or Borrower
  final ReviewType type;
  final int rating; // 1-5
  final String comment;
  final ReviewStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int reportCount;
  final List<String> reportedBy;
  final String? hideReason;

  ReviewModel({
    required this.id,
    required this.bookingId,
    required this.itemId,
    required this.reviewerId,
    required this.revieweeId,
    required this.type,
    required this.rating,
    required this.comment,
    this.status = ReviewStatus.active,
    required this.createdAt,
    this.updatedAt,
    this.reportCount = 0,
    this.reportedBy = const [],
    this.hideReason,
  });

  factory ReviewModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReviewModel(
      id: doc.id,
      bookingId: data['bookingId'] ?? '',
      itemId: data['itemId'] ?? '',
      reviewerId: data['reviewerId'] ?? '',
      revieweeId: data['revieweeId'] ?? '',
      type: ReviewType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => ReviewType.borrowerToItem,
      ),
      rating: data['rating'] ?? 5,
      comment: data['comment'] ?? '',
      status: ReviewStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => ReviewStatus.active,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      reportCount: data['reportCount'] ?? 0,
      reportedBy: List<String>.from(data['reportedBy'] ?? []),
      hideReason: data['hideReason'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'bookingId': bookingId,
      'itemId': itemId,
      'reviewerId': reviewerId,
      'revieweeId': revieweeId,
      'type': type.toString().split('.').last,
      'rating': rating,
      'comment': comment,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'reportCount': reportCount,
      'reportedBy': reportedBy,
      'hideReason': hideReason,
    };
  }
}

