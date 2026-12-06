
import 'package:firebase_auth/firebase_auth.dart';

import 'favorites_manager.dart';
import 'user_profile_manager.dart';
import 'role_manager.dart';

class AuthManager {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;

  static Stream<User?> get authStateChanges =>
      _auth.authStateChanges();

  // AUTENTIFICARE
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await _loadUserData(credential.user!);
  }

  // ÎNREGISTRARE
  static Future<void> register({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;

    // Creăm rolul implicit USER.
    await RoleManager.loadRole(user);

    await FavoritesManager.loadFavorites();
    await UserProfileManager.loadProfile();
  }

  // ÎNCĂRCARE DATE
  static Future<void> _loadUserData(User user) async {
    await RoleManager.loadRole(user);

    await FavoritesManager.loadFavorites();
    await UserProfileManager.loadProfile();
  }

  // DECONECTARE
  static Future<void> signOut() async {
    await _auth.signOut();

    RoleManager.clearRole();

    await FavoritesManager.loadFavorites();
    await UserProfileManager.loadProfile();
  }
}
