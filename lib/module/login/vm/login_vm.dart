import 'package:injectable/injectable.dart';

import '../../../common/vm/base/base.dart';
import '../../../data/auth/auth_repository.dart';

enum LoginError { invalidCredentials, unavailable }

@injectable
class LoginVm extends ViewModel {
  LoginVm(this._auth);

  final IAuthRepository _auth;

  late final _isSubmitting = createSignal<bool>(false, name: 'isSubmitting');
  ReadonlySignal<bool> get isSubmitting => _isSubmitting;

  late final _error = createSignal<LoginError?>(null, name: 'error');
  ReadonlySignal<LoginError?> get error => _error;

  late final _obscurePassword = createSignal<bool>(true, name: 'obscurePassword');
  ReadonlySignal<bool> get obscurePassword => _obscurePassword;

  void togglePasswordVisibility() => _obscurePassword.value = !_obscurePassword.value;

  /// On success the router leaves this page by itself, because the session changed.
  void signIn({required String email, required String password}) => launch(() async {
    if (_isSubmitting.value) return;
    if (email.trim().isEmpty || password.isEmpty) {
      _error.value = LoginError.invalidCredentials;
      return;
    }
    _isSubmitting.value = true;
    _error.value = null;
    try {
      await _auth.signIn(email: email.trim(), password: password);
    } on InvalidCredentialsException {
      _error.value = LoginError.invalidCredentials;
    } catch (_) {
      _error.value = LoginError.unavailable;
    } finally {
      _isSubmitting.value = false;
    }
  });
}
