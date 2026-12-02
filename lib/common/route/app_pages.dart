part of 'app_router.dart';

abstract class AppPages {
  AppPages._();

  static final routes = [
    GoRoute(
      name: Routes.home,
      path: Paths.home,
      builder: (context, state) => const VmProvider<HomeVm>(child: HomePage()),
      routes: [
        // A child of home, opened with `go`, so the address bar shows it and a direct link
        // still has the list underneath.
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
      ],
    ),
    GoRoute(
      name: Routes.login,
      path: Paths.login,
      builder: (context, state) => const VmProvider<LoginVm>(child: LoginPage()),
    ),
  ];
}
