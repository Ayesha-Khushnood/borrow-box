import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  requested,
  accepted,
  declined,
  pickedUp,
  returned,
  completed,
  cancelled,
}

class BookingModel {
  final String id;
  final String itemId;
  final String borrowerId;
  final String ownerId;
  final DateTime startDate;
  final DateTime endDate;
  final String? startTime;
  final String? endTime;
  final BookingStatus status;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? declinedAt;
  final DateTime? pickedUpAt;
  final DateTime? returnedAt;
  final DateTime? completedAt;
  final String? declineReason;
  final double totalAmount;
  final double deposit;
  final double lateFee;
  final String? paymentMethod;
  final String? paymentTransactionId;
  final bool isLocked; // For admin disputes
  final String? lockReason;
  final String? cancellationReason;
  final DateTime? cancelledAt;
  final bool borrowerRated;
  final bool ownerRated;

  BookingModel({
    required this.id,
    required this.itemId,
    required this.borrowerId,
    required this.ownerId,
    required this.startDate,
    required this.endDate,
    this.startTime,
    this.endTime,
    this.status = BookingStatus.requested,
    required this.createdAt,
    this.acceptedAt,
    this.declinedAt,
    this.pickedUpAt,
    this.returnedAt,
    this.completedAt,
    this.declineReason,
    required this.totalAmount,
    this.deposit = 0.0,
    this.lateFee = 0.0,
    this.paymentMethod,
    this.paymentTransactionId,
    this.isLocked = false,
    this.lockReason,
    this.cancellationReason,
    this.cancelledAt,
    this.borrowerRated = false,
    this.ownerRated = false,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BookingModel(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      borrowerId: data['borrowerId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startTime: data['startTime'],
      endTime: data['endTime'],
      status: BookingStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => BookingStatus.requested,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
      declinedAt: (data['declinedAt'] as Timestamp?)?.toDate(),
      pickedUpAt: (data['pickedUpAt'] as Timestamp?)?.toDate(),
      returnedAt: (data['returnedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      declineReason: data['declineReason'],
      totalAmount: (data['totalAmount'] ?? 0.0).toDouble(),
      deposit: (data['deposit'] ?? 0.0).toDouble(),
      lateFee: (data['lateFee'] ?? 0.0).toDouble(),
      paymentMethod: data['paymentMethod'],
      paymentTransactionId: data['paymentTransactionId'],
      isLocked: data['isLocked'] ?? false,
      lockReason: data['lockReason'],
      cancellationReason: data['cancellationReason'],
      cancelledAt: (data['cancelledAt'] as Timestamp?)?.toDate(),
      borrowerRated: data['borrowerRated'] ?? false,
      ownerRated: data['ownerRated'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'borrowerId': borrowerId,
      'ownerId': ownerId,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'startTime': startTime,
      'endTime': endTime,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'acceptedAt': acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'declinedAt': declinedAt != null ? Timestamp.fromDate(declinedAt!) : null,
      'pickedUpAt': pickedUpAt != null ? Timestamp.fromDate(pickedUpAt!) : null,
      'returnedAt': returnedAt != null ? Timestamp.fromDate(returnedAt!) : null,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'declineReason': declineReason,
      'totalAmount': totalAmount,
      'deposit': deposit,
      'lateFee': lateFee,
      'paymentMethod': paymentMethod,
      'paymentTransactionId': paymentTransactionId,
      'isLocked': isLocked,
      'lockReason': lockReason,
      'cancellationReason': cancellationReason,
      'cancelledAt': cancelledAt != null ? Timestamp.fromDate(cancelledAt!) : null,
      'borrowerRated': borrowerRated,
      'ownerRated': ownerRated,
    };
  }

  int get daysCount {
    return endDate.difference(startDate).inDays + 1;
  }

  bool get isOverdue {
    if (status != BookingStatus.pickedUp) return false;
    if (returnedAt != null) return false;
    return DateTime.now().isAfter(endDate);
  }

  Duration? get overdueDuration {
    if (!isOverdue) return null;
    return DateTime.now().difference(endDate);
  }

  bool canCancel() {
    if (status == BookingStatus.completed || status == BookingStatus.cancelled) {
      return false;
    }
    if (status == BookingStatus.requested) {
      final diff = DateTime.now().difference(createdAt);
      return diff.inMinutes <= 5;
    }
    return status == BookingStatus.accepted && pickedUpAt == null;
  }
}

