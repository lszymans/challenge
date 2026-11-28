import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../vm/auth_vm.dart';
import 'app_router.dart';

@singleton
class RouterMiddleware {
  RouterMiddleware();

  static const publicPages = <String>[];

  FutureOr<String?> handle(BuildContext context, GoRouterState state) async {
    final isSignedIn = context.read<AuthVm>().isLoggedIn.peek();
    final isPublicPage = publicPages.contains(state.matchedLocation);

    if (isSignedIn && isPublicPage) {
      return Paths.home;
    }

    return null;
  }
}
