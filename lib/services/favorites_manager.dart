
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoritesManager {
  static final ValueNotifier<Set<String>> favorites =
  ValueNotifier<Set<String>>(<String>{});

  static Future<void> loadFavorites() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      favorites.value = <String>{};
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('user_favorites')
          .doc(user.uid)
          .get();

      final data = doc.data();
      final ids = data?['favoriteProductIds'];

      favorites.value = ids is List
          ? ids.whereType<String>().toSet()
          : <String>{};
    } catch (e) {
      debugPrint('Eroare la incarcarea favoritelor: $e');
    }
  }

  static Future<void> toggle(String productId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final updated = Set<String>.from(favorites.value);

    if (!updated.add(productId)) {
      updated.remove(productId);
    }

    favorites.value = updated;

    try {
      await FirebaseFirestore.instance
          .collection('user_favorites')
          .doc(user.uid)
          .set({
        'favoriteProductIds': updated.toList(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Eroare la salvarea favoritelor: $e');
    }
  }

  static void clearFavorites() {
    favorites.value = <String>{};
  }
}
