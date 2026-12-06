
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProfileManager {
  static final ValueNotifier<Map<String, dynamic>> profile =
  ValueNotifier<Map<String, dynamic>>(<String, dynamic>{});

  static String? get uid => FirebaseAuth.instance.currentUser?.uid;

  static Map<String, dynamic> _defaultProfile() {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
    final defaultName = user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : email.split('@').first;

    return <String, dynamic>{
      'name': defaultName,
      'phone': '',
      'city': '',
      'address': '',
      'favoriteLocker': '',
      'avatarUrl':
      'https://cdn-icons-png.flaticon.com/512/4140/4140048.png',
      'cards': <Map<String, dynamic>>[],
      'orders': <Map<String, dynamic>>[],
      'returns': <Map<String, dynamic>>[],
      'warranties': <Map<String, dynamic>>[],
      'reviews': <Map<String, dynamic>>[],
      'notifications': <Map<String, dynamic>>[],
    };
  }

  static Future<void> loadProfile() async {
    final userId = uid;

    if (userId == null) {
      profile.value = <String, dynamic>{};
      return;
    }

    final base = _defaultProfile();

    try {
      final doc = await FirebaseFirestore.instance
          .collection('user_profiles')
          .doc(userId)
          .get();

      if (doc.exists && doc.data() != null) {
        profile.value = <String, dynamic>{
          ...base,
          ...doc.data()!,
        };
      } else {
        profile.value = base;
        await saveProfile(base);
      }
    } catch (e) {
      debugPrint('Eroare la incarcarea profilului: $e');
      profile.value = base;
    }
  }

  static Future<void> saveProfile(Map<String, dynamic> updated) async {
    final userId = uid;

    if (userId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('user_profiles')
          .doc(userId)
          .set(updated, SetOptions(merge: true));

      profile.value = Map<String, dynamic>.from(updated);
    } catch (e) {
      debugPrint('Eroare la salvarea profilului: $e');
      rethrow;
    }
  }

  static Future<void> addNotification(
      String title, String body) async {
    final current = Map<String, dynamic>.from(profile.value);
    final notifications =
    List<dynamic>.from(current['notifications'] ?? []);

    notifications.insert(0, <String, dynamic>{
      'title': title,
      'body': body,
      'date': 'Acum',
      'read': false,
    });

    current['notifications'] = notifications;
    await saveProfile(current);
  }

  static Future<void> markNotificationAsRead(int index) async {
    final current = Map<String, dynamic>.from(profile.value);
    final notifications =
    List<dynamic>.from(current['notifications'] ?? []);

    if (index < 0 || index >= notifications.length) return;

    notifications[index] = <String, dynamic>{
      ...Map<String, dynamic>.from(notifications[index] as Map),
      'read': true,
    };

    current['notifications'] = notifications;
    await saveProfile(current);
  }

  static void clearProfile() {
    profile.value = <String, dynamic>{};
  }
}
