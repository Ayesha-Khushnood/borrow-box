import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  credit,
  debit,
  topUp,
  payment,
  refund,
  lateFee,
  adjustment,
  earnings,
}

enum TransactionStatus {
  pending,
  completed,
  failed,
  cancelled,
}

class WalletTransactionModel {
  final String id;
  final String userId;
  final TransactionType type;
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final TransactionStatus status;
  final DateTime timestamp;
  final String? description;
  final String? bookingId;
  final String? paymentMethod;
  final String? transactionId;
  final String? adminId; // For admin adjustments
  final String? adminNote; // For admin adjustments

  WalletTransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    this.status = TransactionStatus.pending,
    required this.timestamp,
    this.description,
    this.bookingId,
    this.paymentMethod,
    this.transactionId,
    this.adminId,
    this.adminNote,
  });

  factory WalletTransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WalletTransactionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: TransactionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => TransactionType.credit,
      ),
      amount: (data['amount'] ?? 0.0).toDouble(),
      balanceBefore: (data['balanceBefore'] ?? 0.0).toDouble(),
      balanceAfter: (data['balanceAfter'] ?? 0.0).toDouble(),
      status: TransactionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => TransactionStatus.pending,
      ),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      description: data['description'],
      bookingId: data['bookingId'],
      paymentMethod: data['paymentMethod'],
      transactionId: data['transactionId'],
      adminId: data['adminId'],
      adminNote: data['adminNote'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': type.toString().split('.').last,
      'amount': amount,
      'balanceBefore': balanceBefore,
      'balanceAfter': balanceAfter,
      'status': status.toString().split('.').last,
      'timestamp': Timestamp.fromDate(timestamp),
      'description': description,
      'bookingId': bookingId,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
      'adminId': adminId,
      'adminNote': adminNote,
    };
  }
}

