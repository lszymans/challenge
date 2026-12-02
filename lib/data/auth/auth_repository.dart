import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../dataset/export_repository.dart';

/// A signed-in Customer Success staff member.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  static const staffRoles = {'account_manager', 'head_of_cs'};

  /// Null unless `app_metadata` (writable only by the admin API) grants a staff role.
  static AppUser? fromMetadata({
    required String id,
    required String? email,
    required Map<String, dynamic> appMetadata,
  }) {
    final role = appMetadata['role'];
    final fullName = appMetadata['full_name'];
    if (role is! String || !staffRoles.contains(role)) return null;
    if (fullName is! String || fullName.isEmpty) return null;
    return AppUser(id: id, email: email ?? '', fullName: fullName, role: role);
  }

  final String id;
  final String email;

  /// Matches `customers.account_manager` in the exports.
  final String fullName;
  final String role;
}

/// Wrong email or password, or an account without a staff role.
class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException();
}

abstract class IAuthRepository {
  AppUser? get currentUser;

  /// Emits whenever the session changes (sign in, sign out, expiry).
  Stream<void> get changes;

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();
}

@Singleton(as: IAuthRepository)
class AuthRepository implements IAuthRepository {
  AuthRepository(this._client, this._exportRepository);

  final SupabaseClient _client;
  final IExportRepository _exportRepository;

  @override
  AppUser? get currentUser {
    final user = _client.auth.currentSession?.user;
    if (user == null) return null;
    return AppUser.fromMetadata(id: user.id, email: user.email, appMetadata: user.appMetadata);
  }

  @override
  Stream<void> get changes => _client.auth.onAuthStateChange.map((_) {});

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthApiException catch (e) {
      if (e.code == 'invalid_credentials') throw const InvalidCredentialsException();
      rethrow;
    }
    if (currentUser == null) {
      await signOut();
      throw const InvalidCredentialsException();
    }
  }

  @override
  Future<void> signOut() async {
    // Customer data must not stay readable in memory for whoever uses the browser next.
    _exportRepository.clearCache();
    await _client.auth.signOut(scope: SignOutScope.local);
  }
}
