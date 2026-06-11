import 'package:taskflow/core/errors/failures.dart';
import 'package:taskflow/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow/features/auth/domain/entities/user_entity.dart';
import 'package:taskflow/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.remoteDataSource);

  @override
  Future<UserEntity> login(String email, String password) async {
    try {
      return await remoteDataSource.signIn(email, password);
    } on AuthFailure catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('An unexpected error occurred during login: $e');
    }
  }

  @override
  Future<UserEntity> register(
    String email,
    String password,
    String name,
  ) async {
    try {
      return await remoteDataSource.signUp(email, password, name);
    } on AuthFailure catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('An unexpected error occurred during registration: $e');
    }
  }

  @override
  Future<void> logout() async {
    await remoteDataSource.signOut();
  }

  @override
  Future<UserEntity?> getCurrentSession() async {
    try {
      return await remoteDataSource.getCurrentSession();
    } catch (_) {
      return null;
    }
  }
}
