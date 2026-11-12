import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import '../../domain/entities/auth_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../../core/error/failures.dart';

class AuthRepositoryImpl implements AuthRepository {
  final SharedPreferences sharedPreferences;

  AuthRepositoryImpl({required this.sharedPreferences});

  AuthEntity _user() => AuthEntity(
    id: SessionManager.userId.toString(),
    name: SessionManager.userName,
    email: SessionManager.userEmail,
    token: SessionManager.currentToken!,
  );

  @override
  Future<Either<Failure, AuthEntity>> login(
    String email,
    String password,
  ) async {
    await sharedPreferences.remove('cached_token');
    final result = await SessionManager.loginWithApi(email, password);
    if (result['success'] != true) {
      return Left(
        ServerFailure(result['message']?.toString() ?? 'Login gagal'),
      );
    }
    return Right(_user());
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await SessionManager.logout();
      return const Right(null);
    } catch (_) {
      return const Left(
        CacheFailure('Penyimpanan sesi belum dapat dibersihkan'),
      );
    }
  }

  @override
  Future<Either<Failure, AuthEntity>> checkAuthStatus() async {
    await sharedPreferences.remove('cached_token');
    await SessionManager.initSession();
    if (!SessionManager.isLoggedIn.value) {
      return const Left(
        CacheFailure('Sesi belum dapat diverifikasi. Silakan masuk kembali.'),
      );
    }
    return Right(_user());
  }
}
