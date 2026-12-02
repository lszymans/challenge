part of 'app_router.dart';

abstract class Routes {
  Routes._();

  static const home = Paths.home;
  static const review = 'review';
  static const login = Paths.login;
}

abstract class Paths {
  Paths._();

  static const home = '/';
  static const login = '/login';

  static String loginFrom(String location) =>
      location == home ? login : Uri(path: login, queryParameters: {'from': location}).toString();

  static const reviewPattern = '/review/:customerId';

  static String review(String customerId) => '/review/${Uri.encodeComponent(customerId)}';
}
