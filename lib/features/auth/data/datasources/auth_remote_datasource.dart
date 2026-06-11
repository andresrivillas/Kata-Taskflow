import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taskflow/core/errors/failures.dart';
import 'package:taskflow/core/network/supabase_manager.dart';
import 'package:taskflow/features/auth/domain/entities/user_entity.dart';

const _invalidLoginMessage = 'Email or password is incorrect.';

class AuthRemoteDataSource {
  SupabaseClient? get _client => SupabaseManager.instance.client;

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Supabase is not configured. Please add your project URL and publishable key before signing in.',
      );
    }
    return client;
  }

  Future<UserEntity> signIn(String email, String password) async {
    try {
      final response = await _requireClient().auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AuthFailure('Login failed: User is null');

      return UserEntity(
        id: user.id,
        email: user.email ?? email,
        name: user.userMetadata?['name'] as String? ?? email.split('@')[0],
        createdAt: DateTime.parse(user.createdAt),
      );
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(_friendlyLoginMessage(e));
    }
  }

  Future<UserEntity> signUp(String email, String password, String name) async {
    try {
      final response = await _requireClient().auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Registration failed: User is null');
      }

      return UserEntity(
        id: user.id,
        email: email,
        name: name,
        createdAt: DateTime.parse(user.createdAt),
      );
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(e.toString());
    }
  }

  Future<void> signOut() async {
    try {
      await _client?.auth.signOut();
    } catch (_) {}
  }

  Future<UserEntity?> getCurrentSession() async {
    try {
      final session = _client?.auth.currentSession;
      final user = session?.user;
      if (user != null) {
        return UserEntity(
          id: user.id,
          email: user.email ?? '',
          name:
              user.userMetadata?['name'] as String? ??
              user.email?.split('@')[0] ??
              'User',
          createdAt: DateTime.parse(user.createdAt),
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  String _friendlyLoginMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('invalid login credentials') ||
        message.contains('invalid credentials')) {
      return _invalidLoginMessage;
    }

    return error.toString();
  }
}
