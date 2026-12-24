import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../domain/app_user.dart';

/// Provider for the AuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref: ref);
});

/// Provider for auth state changes.
/// Resilient: if Firebase is not initialized / not configured, this simply
/// reports a logged-out state instead of crashing the app.
final authStateProvider = StreamProvider<User?>((ref) {
  try {
    return FirebaseAuth.instance.authStateChanges();
  } catch (e) {
    debugPrint('Firebase auth unavailable, running logged out: $e');
    return const Stream<User?>.empty();
  }
});

/// Provider for custom auth state (allows bypassing with demo mode)
class CustomAuthState extends Notifier<String?> {
  @override
  String? build() {
    final firebaseUser = ref.watch(authStateProvider).value;
    return firebaseUser?.uid;
  }

  void setDemoMode() {
    state = 'demo_user_id';
  }

  void clear() {
    state = null;
  }
}

final customAuthStateProvider = NotifierProvider<CustomAuthState, String?>(CustomAuthState.new);

/// Provider for current app user data
final currentUserProvider = FutureProvider<AppUser?>((ref) async {
  final userId = ref.watch(customAuthStateProvider);
  if (userId == null) return null;
  if (userId == 'demo_user_id') {
    return AppUser(
      id: 'demo_user_id',
      name: 'Demo Shop Owner',
      email: 'demo@hisaabbook.com',
      role: UserRole.owner,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
  }
  return ref.read(authRepositoryProvider).getUserData(userId);
});

/// Authentication repository handling Firebase Auth and user data
class AuthRepository {
  final Ref ref;

  // Lazily resolved so the app can run (offline / demo mode) even when
  // Firebase has not been initialized.
  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  AuthRepository({required this.ref});

  /// Get current user ID
  String? get currentUserId {
    final customUid = ref.read(customAuthStateProvider);
    if (customUid != null) return customUid;
    return auth.currentUser?.uid;
  }

  /// Get current user display name
  Future<String> getCurrentUserName() async {
    final uid = currentUserId;
    if (uid == null) return 'User';
    if (uid == 'demo_user_id') {
      return 'Demo Shop Owner';
    }
    try {
      final userData = await getUserData(uid);
      if (userData != null && userData.name.isNotEmpty) {
        return userData.name;
      }
    } catch (_) {}
    return auth.currentUser?.displayName ??
        auth.currentUser?.email?.split('@').first ??
        'User';
  }

  /// Sign in with email and password
  Future<UserCredential> signIn(String email, String password) async {
    return await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Sign out
  Future<void> signOut() async {
    ref.read(customAuthStateProvider.notifier).clear();
    try {
      await auth.signOut();
    } catch (e) {
      // Firebase may be unavailable (offline/demo mode) - the local
      // auth state has already been cleared above.
      debugPrint('signOut: $e');
    }
  }

  /// Get user data from Firestore
  Future<AppUser?> getUserData(String userId) async {
    final doc = await firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .get();
    if (doc.exists) {
      return AppUser.fromFirestore(doc);
    }
    return null;
  }

  /// Create or update user data in Firestore
  Future<void> saveUserData(AppUser user) async {
    await firestore
        .collection(AppConstants.usersCollection)
        .doc(user.id)
        .set(user.toFirestore(), SetOptions(merge: true));
  }

  /// Create a new user (for initial setup)
  Future<UserCredential> createUser({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final appUser = AppUser(
      id: credential.user!.uid,
      name: name,
      email: email.trim(),
      role: role,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await saveUserData(appUser);
    return credential;
  }

  /// Update user language preference
  Future<void> updateLanguage(String userId, String language) async {
    await firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .update({
      'language': language,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Reset password
  Future<void> resetPassword(String email) async {
    await auth.sendPasswordResetEmail(email: email.trim());
  }
}
