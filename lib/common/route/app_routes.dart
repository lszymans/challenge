part of 'app_router.dart';

abstract class Routes {
  Routes._();

  static const home = Paths.home;
  static const review = 'review';
}

abstract class Paths {
  Paths._();

  static const home = '/';
  static const reviewPattern = '/review/:customerId';

  static String review(String customerId) => '/review/${Uri.encodeComponent(customerId)}';
}
