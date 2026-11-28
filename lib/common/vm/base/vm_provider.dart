part of 'view_model.dart';

/// Provides a [ViewModel] to its subtree (via `provider`) and drives
/// its lifecycle:
///
/// * `initState`                    -> `onCreate`
/// * [VmRouteObserver] subscription -> `onRouteVisible` / `onRouteHidden`
/// * `AppLifecycleListener`         -> `onAppForeground` / `onAppBackground` / ...
/// * first frame                    -> `onReady`
/// * `dispose`                      -> `onInvisible` + `onDispose`
///
/// By default the ViewModel is resolved from `GetIt` (`@injectable`):
///
/// ```dart
/// VmProvider<AuthVm>(child: const SignInPage())
/// ```
///
/// or created manually:
///
/// ```dart
/// VmProvider<AuthVm>(create: () => AuthVm(GetIt.I()), child: ...)
/// ```
///
/// In widgets use `context.read<AuthVm>()` and read reactively with
/// `SignalBuilder(builder: (context) => Text(vm.name.value))` from `signals`.
///
/// The ViewModel is always created eagerly (never lazily), so lifecycle
/// callbacks work regardless of whether anyone has read it yet.
class VmProvider<T extends ViewModel> extends SingleChildStatefulWidget {
  const VmProvider({super.key, this.create, this.routeObserver, super.child});

  /// ViewModel factory. When `null`, `GetIt.I<T>()` is used.
  final T Function()? create;

  /// Route observer used to track page visibility.
  /// When `null`, `GetIt.I<VmRouteObserver>()` is used.
  final VmRouteObserver? routeObserver;

  @override
  State<VmProvider<T>> createState() => _VmProviderState<T>();
}

class _VmProviderState<T extends ViewModel> extends SingleChildState<VmProvider<T>>
    with RouteAware {
  late final T _vm;
  late final VmRouteObserver _routeObserver;
  ModalRoute<void>? _route;
  bool _routeResolved = false;

  @override
  void initState() {
    super.initState();
    _routeObserver = widget.routeObserver ?? GetIt.I<VmRouteObserver>();
    _vm = widget.create?.call() ?? GetIt.I<T>();
    _vm._attach();
    _VmLifecycleDispatcher.instance.register(_vm);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _vm._markReady();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_routeResolved && identical(route, _route)) return;
    _routeResolved = true;

    if (_route != null) _routeObserver.unsubscribe(this);
    _route = route;

    if (route != null) {
      // subscribe() calls didPush() immediately.
      _routeObserver.subscribe(this, route);
    } else {
      // ViewModel placed above the Navigator (e.g. a global AuthVm) -
      // treat it as always visible.
      _vm._setRouteVisible(true);
    }
  }

  @override
  void didPush() => _vm._setRouteVisible(true);

  @override
  void didPopNext() => _vm._setRouteVisible(true);

  @override
  void didPushNext() => _vm._setRouteVisible(false);

  @override
  void didPop() => _vm._setRouteVisible(false);

  @override
  void dispose() {
    if (_route != null) _routeObserver.unsubscribe(this);
    _VmLifecycleDispatcher.instance.unregister(_vm);
    _vm._detach();
    super.dispose();
  }

  @override
  Widget buildWithChild(BuildContext context, Widget? child) {
    return Provider<T>.value(value: _vm, child: child);
  }
}

/// Shorthand for nesting multiple [VmProvider]s.
///
/// ```dart
/// MultiVmProvider(
///   providers: [VmProvider<HomeVm>(), VmProvider<ProfileVm>()],
///   child: const HomePage(),
/// )
/// ```
class MultiVmProvider extends MultiProvider {
  MultiVmProvider({
    super.key,
    required List<VmProvider<ViewModel>> super.providers,
    super.child,
  });
}
