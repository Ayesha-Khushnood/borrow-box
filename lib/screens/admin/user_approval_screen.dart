import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../core/constants.dart';

class UserApprovalScreen extends StatefulWidget {
  const UserApprovalScreen({super.key});

  @override
  State<UserApprovalScreen> createState() => _UserApprovalScreenState();
}

class _UserApprovalScreenState extends State<UserApprovalScreen> {
  final _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Approval'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection(AppConstants.usersCollection)
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final users = snapshot.data?.docs ?? [];

          if (users.isEmpty) {
            return const Center(
              child: Text('No pending users'),
            );
          }

          // Sort by createdAt descending (client-side to avoid index requirement)
          final sortedUsers = users.toList()
            ..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aDate = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              final bDate = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              return bDate.compareTo(aDate);
            });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedUsers.length,
            itemBuilder: (context, index) {
              final userDoc = sortedUsers[index];
              final user = UserModel.fromFirestore(userDoc);
              return _UserApprovalCard(user: user);
            },
          );
        },
      ),
    );
  }
}

class _UserApprovalCard extends StatelessWidget {
  final UserModel user;

  const _UserApprovalCard({required this.user});

  Future<void> _approveUser(BuildContext context, UserModel user) async {
    final adminId = FirebaseAuth.instance.currentUser?.uid;
    if (adminId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(user.id)
          .update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
      });

      // Log audit
      await FirebaseFirestore.instance
          .collection(AppConstants.auditLogsCollection)
          .add({
        'adminId': adminId,
        'adminName': FirebaseAuth.instance.currentUser?.displayName ?? 'Admin',
        'action': 'userApproved',
        'entityType': 'user',
        'entityId': user.id,
        'description': 'User ${user.email} approved',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User approved'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _rejectUser(BuildContext context, UserModel user) async {
    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason:'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (result != true) return;

    final adminId = FirebaseAuth.instance.currentUser?.uid;
    if (adminId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(user.id)
          .update({
        'status': 'rejected',
        'rejectionReason': reasonController.text.trim(),
      });

      // Log audit
      await FirebaseFirestore.instance
          .collection(AppConstants.auditLogsCollection)
          .add({
        'adminId': adminId,
        'adminName': FirebaseAuth.instance.currentUser?.displayName ?? 'Admin',
        'action': 'userRejected',
        'entityType': 'user',
        'entityId': user.id,
        'description': 'User ${user.email} rejected: ${reasonController.text}',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User rejected'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundImage: user.profileImageUrl != null
              ? CachedNetworkImageProvider(user.profileImageUrl!)
              : null,
          child: user.profileImageUrl == null
              ? const Icon(Icons.person)
              : null,
        ),
        title: Text(user.displayName ?? 'No Name'),
        subtitle: Text(user.email),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoRow('Phone', user.phoneNumber ?? 'Not provided'),
                _InfoRow('Joined', DateFormat('MMM dd, yyyy').format(user.createdAt)),
                if (user.kycInfo != null) ...[
                  const Divider(),
                  const Text(
                    'KYC Information',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _InfoRow('CNIC', user.kycInfo!.maskedCnic),
                  _InfoRow('Status', user.kycInfo!.status.toString().split('.').last),
                  if (user.kycInfo!.cnicFrontImageUrl != null ||
                      user.kycInfo!.cnicBackImageUrl != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (user.kycInfo!.cnicFrontImageUrl != null)
                          Expanded(
                            child: Column(
                              children: [
                                const Text('CNIC Front', style: TextStyle(fontSize: 12)),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () {
                                    // Show full image
                                  },
                                  child: CachedNetworkImage(
                                    imageUrl: user.kycInfo!.cnicFrontImageUrl!,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (user.kycInfo!.cnicBackImageUrl != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              children: [
                                const Text('CNIC Back', style: TextStyle(fontSize: 12)),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () {
                                    // Show full image
                                  },
                                  child: CachedNetworkImage(
                                    imageUrl: user.kycInfo!.cnicBackImageUrl!,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _rejectUser(context, user),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _approveUser(context, user),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        child: const Text('Approve'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

