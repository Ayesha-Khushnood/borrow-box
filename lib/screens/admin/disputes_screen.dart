import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants.dart';
import '../../models/dispute_model.dart';

class DisputesScreen extends StatelessWidget {
  const DisputesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Disputes'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection(AppConstants.disputesCollection)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final disputes = snapshot.data?.docs ?? [];

          if (disputes.isEmpty) {
            return const Center(child: Text('No disputes'));
          }

          // Sort by createdAt descending (client-side to avoid index requirement)
          final sortedDisputes = disputes.toList()
            ..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aDate = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              final bDate = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              return bDate.compareTo(aDate);
            });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedDisputes.length,
            itemBuilder: (context, index) {
              final dispute = DisputeModel.fromFirestore(sortedDisputes[index]);
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  title: Text(dispute.title),
                  subtitle: Text(dispute.description),
                  trailing: Chip(
                    label: Text(dispute.status.toString().split('.').last),
                  ),
                  onTap: () {
                    // Show dispute details
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

