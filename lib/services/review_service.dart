import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_profile_manager.dart';

// REVIEW-URI PUBLICE: products/{productId}/reviews/{userId}
// Documentul are ca ID uid-ul autorului, deci un utilizator poate avea
// un singur review pe produs (îl poate modifica ulterior).
class ReviewService {
  static CollectionReference<Map<String, dynamic>> _collection(
    String productId,
  ) {
    return FirebaseFirestore.instance
        .collection('products')
        .doc(productId)
        .collection('reviews');
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> watch(String productId) {
    return _collection(productId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  static Stream<QuerySnapshot> watchAllPublic() {
    return FirebaseFirestore.instance
        .collectionGroup('reviews')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  static Future<void> submit({
    required String productId,
    required String productName,
    required int stars,
    required String comment,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Trebuie să fii autentificat pentru a lăsa un review.');
    }

    final profile = UserProfileManager.profile.value;
    final String profileName = (profile['name'] ?? '').toString().trim();
    final String author = profileName.isNotEmpty
        ? profileName
        : (user.email ?? 'Client TechStore').split('@').first;

    await _collection(productId).doc(user.uid).set(<String, dynamic>{
      'userId': user.uid,
      'author': author,
      'productId': productId,
      'productName': productName,
      'stars': stars,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Păstrăm o copie și în profil, pentru pagina "Review-urile mele".
    final updated = Map<String, dynamic>.from(profile);
    final list = List<dynamic>.from(updated['reviews'] ?? []);
    list.removeWhere(
      (r) => r is Map && r['productId'] == productId,
    );
    list.insert(0, <String, dynamic>{
      'product': productName,
      'productId': productId,
      'stars': stars,
      'comment': comment,
    });
    updated['reviews'] = list;
    await UserProfileManager.saveProfile(updated);
  }
}
