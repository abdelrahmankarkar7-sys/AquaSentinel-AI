import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/config/app_config.dart';
import '../models/alert_model.dart';
import 'auth_repository.dart';

/// Firebase Authentication + `/users/{uid}` profile repository.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseDatabase? database,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = database ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: AppConfig.firebaseDatabaseUrl,
            );

  final FirebaseAuth _auth;
  final FirebaseDatabase _db;

  @override
  UserProfile? get currentUser {
    final u = _auth.currentUser;
    if (u == null) return null;
    return UserProfile(
      uid: u.uid,
      name: u.displayName ?? 'مزارع',
      farmName: 'مزرعتي',
      email: u.email ?? '',
    );
  }

  @override
  Stream<UserProfile?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((u) async {
      if (u == null) return null;
      final snap = await _db.ref('users/${u.uid}').get();
      if (snap.exists && snap.value is Map) {
        final data = snap.value as Map<dynamic, dynamic>;
        final pondsMap = data['ponds'] as Map<dynamic, dynamic>? ?? const {};
        return UserProfile(
          uid: u.uid,
          name: (data['name'] as String?) ?? (u.displayName ?? 'مزارع'),
          farmName: (data['farmName'] as String?) ?? 'مزرعتي',
          email: (data['email'] as String?) ?? (u.email ?? ''),
          pondIds: pondsMap.keys.map((k) => k.toString()).toList(),
        );
      }
      return UserProfile(
        uid: u.uid,
        name: u.displayName ?? 'مزارع',
        farmName: 'مزرعتي',
        email: u.email ?? '',
      );
    });
  }

  @override
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: identifier.trim(),
        password: password,
      );
      final u = cred.user!;
      final snap = await _db.ref('users/${u.uid}').get();
      if (snap.exists && snap.value is Map) {
        final data = snap.value as Map<dynamic, dynamic>;
        final pondsMap = data['ponds'] as Map<dynamic, dynamic>? ?? const {};
        return UserProfile(
          uid: u.uid,
          name: (data['name'] as String?) ?? (u.displayName ?? 'مزارع'),
          farmName: (data['farmName'] as String?) ?? 'مزرعتي',
          email: (data['email'] as String?) ?? (u.email ?? identifier.trim()),
          pondIds: pondsMap.keys.map((k) => k.toString()).toList(),
        );
      }
      return UserProfile(
        uid: u.uid,
        name: u.displayName ?? 'مزارع',
        farmName: 'مزرعتي',
        email: u.email ?? identifier.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    required String farmName,
  }) async {
    final u = _auth.currentUser;
    if (u == null) {
      throw Exception('يرجى تسجيل الدخول أولاً');
    }
    await u.updateDisplayName(name.trim());
    await _db.ref('users/${u.uid}').update({
      'name': name.trim(),
      'farmName': farmName.trim(),
    });
    return UserProfile(
      uid: u.uid,
      name: name.trim(),
      farmName: farmName.trim(),
      email: u.email ?? '',
    );
  }

  @override
  Future<UserProfile> register({
    required String name,
    required String farmName,
    required String identifier,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: identifier.trim(),
        password: password,
      );
      final u = cred.user!;
      await u.updateDisplayName(name.trim());
      await _db.ref('users/${u.uid}').set({
        'name': name.trim(),
        'farmName': farmName.trim(),
        'email': identifier.trim(),
        'ponds': {AppConfig.defaultPondId: true},
      });
      return UserProfile(
        uid: u.uid,
        name: name.trim(),
        farmName: farmName.trim(),
        email: identifier.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _mapAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' => 'لا يوجد حساب مسجل بهذا البريد',
      'wrong-password' || 'invalid-credential' =>
        'البريد الإلكتروني أو كلمة المرور غير صحيحة',
      'email-already-in-use' => 'هذا البريد الإلكتروني مستخدم بالفعل',
      'invalid-email' => 'صيغة البريد الإلكتروني غير صحيحة',
      'weak-password' => 'كلمة المرور ضعيفة، استخدم 8 حروف على الأقل',
      'network-request-failed' => 'تحقق من اتصالك بالإنترنت',
      _ => 'حدث خطأ أثناء المصادقة (${e.code})',
    };
  }
}
