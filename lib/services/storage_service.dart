import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import '../core/constants.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadProfileImage(String userId, File imageFile) async {
    try {
      final ref = _storage
          .ref()
          .child(AppConstants.profileImagesPath)
          .child('$userId-${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  Future<String> uploadItemImage(String itemId, File imageFile, int index) async {
    try {
      final ref = _storage
          .ref()
          .child(AppConstants.itemImagesPath)
          .child(itemId)
          .child('$index-${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  Future<String> uploadKYCImage(
      String userId, File imageFile, String type) async {
    try {
      final ref = _storage
          .ref()
          .child(AppConstants.kycImagesPath)
          .child(userId)
          .child('$type-${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  Future<String> uploadChatImage(String bookingId, File imageFile) async {
    try {
      final ref = _storage
          .ref()
          .child(AppConstants.chatImagesPath)
          .child(bookingId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      // Ignore errors for deletion
    }
  }
}

