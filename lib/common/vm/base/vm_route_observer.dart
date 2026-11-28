import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

/// Lets `VmProvider` know whether its page is currently at the top
/// of the navigation stack.
///
/// Registered in DI as a singleton. It must be added to `observers` in
/// `GoRouter` (and in every `ShellRoute` that has its own Navigator);
/// otherwise `onRouteVisible` / `onRouteHidden` won't be called after
/// the initial display.
@singleton
class VmRouteObserver extends RouteObserver<ModalRoute<void>> {}
