
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';

import 'favorites_manager.dart';
import 'user_profile_manager.dart';
import 'role_manager.dart';

class AuthManager {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;

  static Stream<User?> get authStateChanges =>
      _auth.authStateChanges();

  static StreamSubscription<User?>? _authSubscription;

  static void initialize() {
    _authSubscription?.cancel();

    _authSubscription = authStateChanges.listen((user) async {
      if (user != null) {
        await _loadUserData(user);
      } else {
        RoleManager.clearRole();
      }
    });
  }

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> register({
    required String email,
    required String password,
  }) async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> _loadUserData(User user) async {
    await RoleManager.loadRole(user);
    await FavoritesManager.loadFavorites();
    await UserProfileManager.loadProfile();
  }

  static Future<void> signOut() async {
    await _auth.signOut();
    RoleManager.clearRole();
    await FavoritesManager.loadFavorites();
    await UserProfileManager.loadProfile();
  }
}
