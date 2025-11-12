import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../core/constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String displayName,
    String? phoneNumber,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        try {
          await userCredential.user!.updateDisplayName(displayName);
        } catch (e) {
          // Continue even if display name update fails
        }

        final userModel = UserModel(
          id: userCredential.user!.uid,
          email: email,
          displayName: displayName,
          phoneNumber: phoneNumber,
          createdAt: DateTime.now(),
          status: UserStatus.pending,
        );

        // Try to save to Firestore with timeout, but don't fail signup if it times out
        try {
          await _firestore
              .collection(AppConstants.usersCollection)
              .doc(userCredential.user!.uid)
              .set(userModel.toFirestore())
              .timeout(
                const Duration(seconds: 5),
                onTimeout: () {
                  // Firestore write will be queued and synced when connection is available
                },
              );
        } catch (e) {
          // If Firestore write fails, user is still created in Auth
          // The data will be synced when connection is available (Firestore offline persistence)
          // We don't throw here to allow signup to complete
        }

        return userCredential;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  Future<UserCredential?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<UserModel?> getUserData(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get()
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              throw Exception('Timeout');
            },
          );

      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> updateUserData(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .update(data)
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              // Firestore update will be queued and synced when connection is available
            },
          );
    } catch (e) {
      // If update fails, it will be queued by Firestore offline persistence
      // Re-throw only if it's not a timeout/network issue
      if (e.toString().contains('timeout') || 
          e.toString().contains('network') ||
          e.toString().contains('UNAVAILABLE')) {
        // Silently fail for network issues - Firestore will sync when online
        return;
      }
      rethrow;
    }
  }

  Stream<UserModel?> getUserDataStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    });
  }

  Future<bool> isUserApproved(String userId) async {
    final user = await getUserData(userId);
    return user?.status == UserStatus.approved;
  }
}

