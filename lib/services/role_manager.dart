
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class RoleManager {
  static final ValueNotifier<String?> role =
  ValueNotifier<String?>(null);

  static final ValueNotifier<bool> isLoading =
  ValueNotifier<bool>(false);

  static bool get isAdmin => role.value == 'admin';
  static bool get isUser => role.value == 'user';

  static Future<void> loadRole(User user) async {
    isLoading.value = true;

    try {
      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        final savedRole = data['role'];

        if (savedRole == 'admin' || savedRole == 'user') {
          role.value = savedRole;
        } else {
          role.value = null;
        }
      } else {
        // Orice cont nou primește automat rolul user.
        await docRef.set({
          'email': user.email,
          'role': 'user',
          'createdAt': FieldValue.serverTimestamp(),
        });

        role.value = 'user';
      }
    } catch (e) {
      debugPrint('Eroare la încărcarea rolului: $e');
      role.value = null;
    } finally {
      isLoading.value = false;
    }
  }

  static void clearRole() {
    role.value = null;
  }
}
