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
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final disputes = snapshot.data?.docs ?? [];

          if (disputes.isEmpty) {
            return const Center(child: Text('No disputes'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: disputes.length,
            itemBuilder: (context, index) {
              final dispute = DisputeModel.fromFirestore(disputes[index]);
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

