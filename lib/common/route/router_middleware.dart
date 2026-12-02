import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/auth_repository.dart';
import 'app_router.dart';

@singleton
class RouterMiddleware {
  RouterMiddleware(this._auth);

  final IAuthRepository _auth;

  Stream<void> get authChanges => _auth.changes;

  String? handle(BuildContext context, GoRouterState state) => redirectFor(state.uri);

  /// Null to stay on [uri]; otherwise where to go instead.
  String? redirectFor(Uri uri) {
    final isSignedIn = _auth.currentUser != null;
    final isLogin = uri.path == Paths.login;

    if (!isSignedIn) {
      return isLogin ? null : Paths.loginFrom(uri.toString());
    }
    if (isLogin) {
      final from = uri.queryParameters['from'];
      // Only in-app paths, so a crafted link cannot send the user elsewhere.
      final safe = from != null && from.startsWith('/') && !from.startsWith('//');
      return safe ? from : Paths.home;
    }
    return null;
  }
}
