import '../repositories/auth_repository.dart';

class SignInWithApple {
  const SignInWithApple(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String redirectTo,
  }) {
    return _repository.signInWithApple(
      redirectTo: redirectTo,
    );
  }
}