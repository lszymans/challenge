import 'package:injectable/injectable.dart';

import 'base/base.dart';

@injectable
class AuthVm extends ViewModel {
  AuthVm();

  late final _isLoggedIn = createSignal<bool>(true);
  ReadonlySignal<bool> get isLoggedIn => _isLoggedIn;
}
