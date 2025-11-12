import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants.dart';
import '../../models/review_model.dart';

class ReviewsModerationScreen extends StatelessWidget {
  const ReviewsModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reviews Moderation'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection(AppConstants.reviewsCollection)
            .where('status', isEqualTo: 'reported')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final reviews = snapshot.data?.docs ?? [];

          if (reviews.isEmpty) {
            return const Center(child: Text('No reported reviews'));
          }

          // Sort by createdAt descending (client-side to avoid index requirement)
          final sortedReviews = reviews.toList()
            ..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aDate = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              final bDate = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              return bDate.compareTo(aDate);
            });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedReviews.length,
            itemBuilder: (context, index) {
              final review = ReviewModel.fromFirestore(sortedReviews[index]);
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  title: Text(review.comment),
                  subtitle: Text('Rating: ${review.rating}/5'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility_off),
                        onPressed: () {
                          // Hide review
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.check),
                        onPressed: () {
                          // Restore review
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

