import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../models/alert_model.dart';

abstract class AuthRepository {
  UserProfile? get currentUser;
  Stream<UserProfile?> authStateChanges();

  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  });

  Future<UserProfile> register({
    required String name,
    required String farmName,
    required String identifier,
    required String password,
  });

  Future<UserProfile> updateProfile({
    required String name,
    required String farmName,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class _StoredAccount {
  const _StoredAccount({
    required this.uid,
    required this.name,
    required this.farmName,
    required this.email,
    required this.password,
  });

  final String uid;
  final String name;
  final String farmName;
  final String email;
  final String password;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'farmName': farmName,
        'email': email,
        'password': password,
      };

  factory _StoredAccount.fromJson(Map<String, dynamic> json) {
    return _StoredAccount(
      uid: (json['uid'] as String?) ?? 'demo_user',
      name: (json['name'] as String?) ?? 'مزارع',
      farmName: (json['farmName'] as String?) ?? 'مزرعتي',
      email: (json['email'] as String?) ?? '',
      password: (json['password'] as String?) ?? '',
    );
  }

  UserProfile toProfile() => UserProfile(
        uid: uid,
        name: name,
        farmName: farmName,
        email: email,
        pondIds: const [AppConfig.defaultPondId],
      );
}

/// Persistent local auth repository used when [AppConfig.useMockData] is true.
///
/// Saves registered accounts (name, farmName, email, password) and the active
/// session in [SharedPreferences] so the user stays logged in across restarts
/// and retains their real farmer/farm name when signing back in.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository([this._prefs]) {
    _loadFromPrefs();
  }

  static const String _accountsKey = 'aq_accounts_v1';
  static const String _currentKey = 'aq_current_email_v1';

  final SharedPreferences? _prefs;
  final _controller = StreamController<UserProfile?>.broadcast();
  final Map<String, _StoredAccount> _accounts = {};
  UserProfile? _user;

  void _loadFromPrefs() {
    // Always keep one built-in demo account available for quick testing.
    _accounts['example@mail.com'] = const _StoredAccount(
      uid: 'demo_user',
      name: 'مزارع تجريبي',
      farmName: 'مزرعة كفر الشيخ',
      email: 'example@mail.com',
      password: '123456',
    );

    final rawAccounts = _prefs?.getString(_accountsKey);
    if (rawAccounts != null && rawAccounts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawAccounts) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          if (entry.value is Map<String, dynamic>) {
            _accounts[entry.key] = _StoredAccount.fromJson(
              entry.value as Map<String, dynamic>,
            );
          }
        }
      } catch (_) {}
    }

    final currentKey = _prefs?.getString(_currentKey);
    if (currentKey != null && _accounts.containsKey(currentKey)) {
      _user = _accounts[currentKey]!.toProfile();
    }
  }

  Future<void> _saveAccounts() async {
    if (_prefs == null) return;
    final encoded = jsonEncode(
      _accounts.map((k, v) => MapEntry(k, v.toJson())),
    );
    await _prefs.setString(_accountsKey, encoded);
  }

  Future<void> _saveCurrentKey(String? key) async {
    if (_prefs == null) return;
    if (key == null) {
      await _prefs.remove(_currentKey);
    } else {
      await _prefs.setString(_currentKey, key);
    }
  }

  @override
  UserProfile? get currentUser => _user;

  @override
  Stream<UserProfile?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final key = identifier.trim().toLowerCase();
    final account = _accounts[key];
    if (account == null) {
      throw Exception(
        'لا يوجد حساب مسجل بهذا البريد، اضغط على "حساب جديد" للتسجيل',
      );
    }
    if (account.password != password) {
      throw Exception('كلمة المرور غير صحيحة');
    }

    _user = account.toProfile();
    await _saveCurrentKey(key);
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<UserProfile> register({
    required String name,
    required String farmName,
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final trimmedEmail = identifier.trim();
    final key = trimmedEmail.toLowerCase();

    if (_accounts.containsKey(key) && key != 'example@mail.com') {
      throw Exception(
        'هذا البريد مسجل بالفعل، يمكنك تسجيل الدخول مباشرة',
      );
    }

    final account = _StoredAccount(
      uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      farmName: farmName.trim(),
      email: trimmedEmail,
      password: password,
    );

    _accounts[key] = account;
    await _saveAccounts();
    await _saveCurrentKey(key);
    _user = account.toProfile();
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    required String farmName,
  }) async {
    final current = _user;
    if (current == null) {
      throw Exception('لا يوجد مستخدم مسجل حالياً');
    }
    final key = current.email.trim().toLowerCase();
    final existing = _accounts[key];
    final updatedAccount = _StoredAccount(
      uid: current.uid,
      name: name.trim(),
      farmName: farmName.trim(),
      email: current.email,
      password: existing?.password ?? '123456',
    );
    _accounts[key] = updatedAccount;
    await _saveAccounts();
    _user = updatedAccount.toProfile();
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _saveCurrentKey(null);
    _controller.add(null);
  }
}
