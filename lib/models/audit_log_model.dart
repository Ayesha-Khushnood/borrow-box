import 'package:cloud_firestore/cloud_firestore.dart';

enum AuditAction {
  userApproved,
  userRejected,
  userKYCApproved,
  userKYCRejected,
  itemApproved,
  itemRejected,
  bookingOverridden,
  bookingLocked,
  bookingUnlocked,
  walletCredited,
  walletDebited,
  reviewHidden,
  reviewRestored,
  disputeResolved,
  disputeAssigned,
}

class AuditLogModel {
  final String id;
  final String adminId;
  final String adminName;
  final AuditAction action;
  final String entityType; // 'user', 'item', 'booking', etc.
  final String entityId;
  final String description;
  final Map<String, dynamic>? metadata;
  final DateTime timestamp;
  final String? ipAddress;

  AuditLogModel({
    required this.id,
    required this.adminId,
    required this.adminName,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.description,
    this.metadata,
    required this.timestamp,
    this.ipAddress,
  });

  factory AuditLogModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AuditLogModel(
      id: doc.id,
      adminId: data['adminId'] ?? '',
      adminName: data['adminName'] ?? '',
      action: AuditAction.values.firstWhere(
        (e) => e.toString().split('.').last == data['action'],
        orElse: () => AuditAction.userApproved,
      ),
      entityType: data['entityType'] ?? '',
      entityId: data['entityId'] ?? '',
      description: data['description'] ?? '',
      metadata: data['metadata'] as Map<String, dynamic>?,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      ipAddress: data['ipAddress'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'adminId': adminId,
      'adminName': adminName,
      'action': action.toString().split('.').last,
      'entityType': entityType,
      'entityId': entityId,
      'description': description,
      'metadata': metadata,
      'timestamp': Timestamp.fromDate(timestamp),
      'ipAddress': ipAddress,
    };
  }
}

