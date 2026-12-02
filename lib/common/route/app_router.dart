import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

import '../../module/error/page_not_found_page.dart';
import '../../module/home/home_page.dart';
import '../../module/home/vm/home_vm.dart';
import '../../module/login/login_page.dart';
import '../../module/login/vm/login_vm.dart';
import '../../module/review/review_page.dart';
import '../../module/review/vm/review_vm.dart';
import '../vm/base/base.dart';
import 'router_middleware.dart';

part 'app_pages.dart';
part 'app_routes.dart';

@singleton
class AppRouter {
  AppRouter(RouterMiddleware routerMiddleware, VmRouteObserver vmRouteObserver)
    : router = GoRouter(
        initialLocation: Paths.home,
        debugLogDiagnostics: kDebugMode,
        routes: AppPages.routes,
        redirect: routerMiddleware.handle,
        refreshListenable: _StreamListenable(routerMiddleware.authChanges),
        observers: [vmRouteObserver],
        errorPageBuilder: (context, state) =>
            getTransitionPage(child: const PageNotFoundPage(), state: state),
      );

  final GoRouter router;

  final GlobalKey<ScaffoldState> homeScaffoldKey = GlobalKey(
    debugLabel: 'homeScaffoldKey',
  );

  static Page<void> getPage({
    required Widget child,
    required GoRouterState state,
  }) {
    return MaterialPage(key: state.pageKey, child: child);
  }

  static Page<void> getTransitionPage({
    required Widget child,
    required GoRouterState state,
  }) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(animation),
          child: SlideTransition(
            position: Tween(
              begin: Offset.zero,
              end: const Offset(-1, 0),
            ).animate(secondaryAnimation),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 200),
    );
  }
}

/// Re-runs the redirect on every auth change. Lives as long as the app, like the router.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<void> stream) {
    // Errors (e.g. a failed token refresh) also end in a session change worth re-checking.
    _subscription = stream.listen(
      (_) => notifyListeners(),
      onError: (Object _) => notifyListeners(),
    );
  }

  late final StreamSubscription<void> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
