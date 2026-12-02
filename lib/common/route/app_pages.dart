part of 'app_router.dart';

abstract class AppPages {
  AppPages._();

  static final routes = [
    GoRoute(
      name: Routes.home,
      path: Paths.home,
      builder: (context, state) => const VmProvider<HomeVm>(child: HomePage()),
      routes: const [],
    ),
    GoRoute(
      name: Routes.login,
      path: Paths.login,
      builder: (context, state) => const VmProvider<LoginVm>(child: LoginPage()),
    ),
    GoRoute(
      name: Routes.review,
      path: Paths.reviewPattern,
      builder: (context, state) {
        final customerId = state.pathParameters['customerId']!;
        return VmProvider<ReviewVm>(
          create: () => GetIt.I<ReviewVm>(param1: customerId),
          child: const ReviewPage(),
        );
      },
    ),
  ];
}
