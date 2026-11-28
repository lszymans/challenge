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
  ];
}
