import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/wallet_transaction_model.dart';
import '../models/user_model.dart';
import '../core/constants.dart';

class WalletService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addTransaction(WalletTransactionModel transaction) async {
    final batch = _firestore.batch();

    // Add transaction
    final transactionRef = _firestore
        .collection(AppConstants.walletTransactionsCollection)
        .doc();
    batch.set(transactionRef, transaction.toFirestore());

    // Update user wallet balance
    final userRef =
        _firestore.collection(AppConstants.usersCollection).doc(transaction.userId);
    batch.update(userRef, {
      'walletBalance': transaction.balanceAfter,
      if (transaction.type == TransactionType.earnings)
        'totalEarned': FieldValue.increment(transaction.amount),
      if (transaction.type == TransactionType.payment ||
          transaction.type == TransactionType.debit)
        'totalSpent': FieldValue.increment(transaction.amount),
    });

    await batch.commit();
  }

  Stream<List<WalletTransactionModel>> getTransactionsStream(String userId) {
    // Note: orderBy with where requires composite index
    // For now, we'll sort client-side to avoid index requirement
    // In production, create the composite index as shown in error messages
    return _firestore
        .collection(AppConstants.walletTransactionsCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final transactions = snapshot.docs
              .map((doc) => WalletTransactionModel.fromFirestore(doc))
              .toList();
          // Sort by timestamp descending (client-side)
          transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return transactions;
        });
  }

  Future<double> getWalletBalance(String userId) async {
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .get();
    return (doc.data()?['walletBalance'] ?? 0.0).toDouble();
  }

  Future<void> creditWallet({
    required String userId,
    required double amount,
    required String description,
    String? adminId,
    String? adminNote,
  }) async {
    final currentBalance = await getWalletBalance(userId);
    final newBalance = currentBalance + amount;

    final transaction = WalletTransactionModel(
      id: '',
      userId: userId,
      type: adminId != null ? TransactionType.adjustment : TransactionType.credit,
      amount: amount,
      balanceBefore: currentBalance,
      balanceAfter: newBalance,
      status: TransactionStatus.completed,
      timestamp: DateTime.now(),
      description: description,
      adminId: adminId,
      adminNote: adminNote,
    );

    await addTransaction(transaction);
  }

  Future<bool> debitWallet({
    required String userId,
    required double amount,
    required String description,
    String? bookingId,
  }) async {
    final currentBalance = await getWalletBalance(userId);
    
    // TODO: Re-enable balance check when payment system is set up
    // For now, allow negative balance for testing
    /*
    if (currentBalance < amount) {
      return false;
    }
    */

    final newBalance = currentBalance - amount;

    final transaction = WalletTransactionModel(
      id: '',
      userId: userId,
      type: TransactionType.debit,
      amount: amount,
      balanceBefore: currentBalance,
      balanceAfter: newBalance,
      status: TransactionStatus.completed,
      timestamp: DateTime.now(),
      description: description,
      bookingId: bookingId,
    );

    await addTransaction(transaction);
    return true;
  }
}

