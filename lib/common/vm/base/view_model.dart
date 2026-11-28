import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:signals/signals.dart' as s;

import 'vm_event.dart';
import 'vm_route_observer.dart';
import 'vm_state.dart';

part 'vm_lifecycle_dispatcher.dart';
part 'vm_provider.dart';

/// Base class for all ViewModels (e.g. `AuthVm`, `HomeVm`).
///
/// State lives in signals created with [createSignal], [createComputed]
/// and [createEffect] - they are disposed automatically after `onDispose`.
///
/// Note: the helpers are intentionally not named `signal`/`computed`/`effect`.
/// In Dart an imported top-level function shadows an inherited method, so
/// `signal(0)` in a subclass would silently bypass auto-disposal.
/// Since the helpers are instance methods, fields must be declared `late`:
///
/// ```dart
/// @injectable
/// class CounterVm extends ViewModel {
///   late final count = createSignal(0);
///   late final isEven = createComputed(() => count.value.isEven);
///
///   void increment() => count.value++;
///
///   @override
///   void onVisible() => _startPolling();
///
///   @override
///   void onInvisible() => _stopPolling();
/// }
/// ```
///
/// ## Callback order
///
/// ```text
/// onCreate
///   -> onRouteVisible -> onVisible          (page on top and app in foreground)
///   -> onReady                              (after the first frame)
///   ...
///   -> onAppBackground -> onInvisible       (app minimized)
///   -> onAppForeground -> onVisible         (app back in foreground)
///   -> onRouteHidden   -> onInvisible       (another page pushed on top)
///   -> onRouteVisible  -> onVisible         (back to this page)
///   ...
/// onInvisible (if it was visible) -> onDispose
/// ```
///
/// Callbacks are driven by [VmProvider] - a ViewModel created manually and
/// not attached to the widget tree receives none of them.
abstract class ViewModel {
  ViewModel();

  // ---------------------------------------------------------------------------
  // Lifecycle state
  // ---------------------------------------------------------------------------

  VmState _state = VmState.initial;

  /// Current lifecycle stage.
  VmState get state => _state;

  /// `true` after `onDispose` - signals must no longer be written.
  bool get isDisposed => _state == VmState.disposed;

  /// `true` between `onCreate` and `onDispose`.
  bool get isAlive => _state.isAlive;

  bool _appInForeground = true;
  bool _routeVisible = false;
  bool _visible = false;

  final s.Signal<bool> _appInForegroundSignal = s.signal(true);
  final s.Signal<bool> _routeVisibleSignal = s.signal(false);
  final s.Signal<bool> _visibleSignal = s.signal(false);

  /// Whether the app is in the foreground (reactive).
  s.ReadonlySignal<bool> get isAppInForeground => _appInForegroundSignal;

  /// Whether this ViewModel's page is at the top of the navigation stack (reactive).
  s.ReadonlySignal<bool> get isRouteVisible => _routeVisibleSignal;

  /// Whether the page is actually visible to the user:
  /// route on top **and** app in the foreground (reactive).
  s.ReadonlySignal<bool> get isVisible => _visibleSignal;

  final List<VoidCallback> _disposers = [];

  // ---------------------------------------------------------------------------
  // Callbacks - override in subclasses
  // ---------------------------------------------------------------------------

  /// The ViewModel was attached to the widget tree. A good place to start
  /// subscriptions and the initial data fetch.
  @protected
  void onCreate() {}

  /// The first frame has been rendered - it is safe to emit events that
  /// show dialogs/snackbars or navigate.
  @protected
  void onReady() {}

  /// The ViewModel is being destroyed. Signals are still readable; resources
  /// registered through the helpers are released right after this callback.
  @protected
  void onDispose() {}

  /// The page became actually visible (route on top and app in the
  /// foreground). Equivalent of Android's `onResume`.
  @protected
  void onVisible() {}

  /// The page stopped being visible (app minimized, covered by another page
  /// or destroyed). Equivalent of Android's `onPause`.
  @protected
  void onInvisible() {}

  /// This ViewModel's page reached the top of the navigation stack
  /// (first display or returning from another page).
  @protected
  void onRouteVisible() {}

  /// Another page was pushed on top, or this page was popped.
  @protected
  void onRouteHidden() {}

  /// The app returned to the foreground (e.g. restored from minimized state
  /// or the browser tab became active again).
  @protected
  void onAppForeground() {}

  /// The app was minimized / hidden (e.g. switched browser tab, went
  /// to the launcher).
  @protected
  void onAppBackground() {}

  /// The app has focus and receives input ([AppLifecycleState.resumed]).
  @protected
  void onAppResumed() {}

  /// The app is visible but lost focus - e.g. iOS control center, browser
  /// window in the background ([AppLifecycleState.inactive]).
  @protected
  void onAppInactive() {}

  /// The app is paused and may be killed soon ([AppLifecycleState.paused]).
  /// Last chance to persist state.
  @protected
  void onAppPaused() {}

  /// The app is resuming from [AppLifecycleState.paused].
  @protected
  void onAppRestarted() {}

  /// The Flutter engine is detaching from the view ([AppLifecycleState.detached]).
  @protected
  void onAppDetached() {}

  /// Every [AppLifecycleState] change - the raw stream of states.
  @protected
  void onAppLifecycleChanged(AppLifecycleState state) {}

  // ---------------------------------------------------------------------------
  // Helpers - signals and resources disposed automatically
  // ---------------------------------------------------------------------------

  /// Creates a [s.Signal] disposed together with the ViewModel.
  @protected
  s.Signal<T> createSignal<T>(T value, {String? name}) {
    final created = s.signal<T>(value, options: s.SignalOptions<T>(name: name));
    _disposers.add(created.dispose);
    return created;
  }

  /// Creates a [s.Computed] disposed together with the ViewModel.
  @protected
  s.Computed<T> createComputed<T>(T Function() compute, {String? name}) {
    final created = s.computed<T>(compute, options: s.ComputedOptions<T>(name: name));
    _disposers.add(created.dispose);
    return created;
  }

  /// Creates an effect reacting to signal changes, disposed together with
  /// the ViewModel. Returns a function that stops the effect earlier.
  @protected
  s.EffectCleanup createEffect(dynamic Function() fn, {String? name}) {
    final cleanup = s.effect(fn, options: s.EffectOptions(name: name));
    _disposers.add(cleanup);
    return cleanup;
  }

  /// Creates a one-shot UI event (navigation, snackbar...), closed together
  /// with the ViewModel. Listen to it with [VmEventListener].
  @protected
  VmEvent<T> createEvent<T>() {
    final created = VmEvent<T>();
    _disposers.add(created.close);
    return created;
  }

  /// Registers an arbitrary cleanup action (Timer, controller, etc.).
  /// Actions run in reverse registration order.
  @protected
  void addDisposer(VoidCallback disposer) {
    if (isDisposed) {
      disposer();
      return;
    }
    _disposers.add(disposer);
  }

  /// Subscribes to [stream] and cancels the subscription together with
  /// the ViewModel.
  @protected
  StreamSubscription<T> listen<T>(
    Stream<T> stream,
    void Function(T value) onData, {
    Function? onError,
  }) {
    final subscription = stream.listen(onData, onError: onError);
    addDisposer(() => unawaited(subscription.cancel()));
    return subscription;
  }

  /// Runs an async action in the ViewModel's scope (like `viewModelScope.launch`).
  ///
  /// If the ViewModel is disposed during an `await`, writing to a signal
  /// won't crash the app - `SignalsWriteAfterDisposeError` is ignored.
  /// Other errors go to [onError] or to `FlutterError.reportError`.
  ///
  /// ```dart
  /// void load() => launch(() async {
  ///   isLoading.value = true;
  ///   final data = await _repo.fetch();
  ///   items.value = data;          // safe even after leaving the page
  ///   isLoading.value = false;
  /// });
  /// ```
  @protected
  void launch(
    Future<void> Function() body, {
    void Function(Object error, StackTrace stackTrace)? onError,
  }) {
    if (isDisposed) return;
    unawaited(_runGuarded(body, onError));
  }

  Future<void> _runGuarded(
    Future<void> Function() body,
    void Function(Object error, StackTrace stackTrace)? onError,
  ) async {
    try {
      await body();
      // Writing to a signal after disposal is an expected race with `await`.
      // ignore: avoid_catching_errors
    } on s.SignalsWriteAfterDisposeError {
      if (!isDisposed) rethrow;
    } catch (error, stackTrace) {
      if (isDisposed) return;
      if (onError != null) {
        onError(error, stackTrace);
      } else {
        _reportError(error, stackTrace, 'launch');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Internal lifecycle handling - driven by VmProvider / dispatcher
  // ---------------------------------------------------------------------------

  void _attach() {
    assert(_state == VmState.initial, '$runtimeType has already been attached ($_state).');
    _state = VmState.created;
    _guard('onCreate', onCreate);
  }

  void _markReady() {
    if (_state != VmState.created) return;
    _state = VmState.ready;
    _guard('onReady', onReady);
  }

  void _detach() {
    if (isDisposed) return;
    if (_visible) {
      _visible = false;
      _visibleSignal.value = false;
      _guard('onInvisible', onInvisible);
    }
    _guard('onDispose', onDispose);
    _state = VmState.disposed;

    for (final disposer in _disposers.reversed) {
      try {
        disposer();
      } catch (error, stackTrace) {
        _reportError(error, stackTrace, 'dispose');
      }
    }
    _disposers.clear();
    _appInForegroundSignal.dispose();
    _routeVisibleSignal.dispose();
    _visibleSignal.dispose();
  }

  void _initAppState(AppLifecycleState? state) {
    _appInForeground = switch (state) {
      null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      _ => false,
    };
    _appInForegroundSignal.value = _appInForeground;
  }

  void _setAppInForeground(bool value) {
    if (!isAlive || _appInForeground == value) return;
    _appInForeground = value;
    _appInForegroundSignal.value = value;
    if (value) {
      _guard('onAppForeground', onAppForeground);
    } else {
      _guard('onAppBackground', onAppBackground);
    }
    _updateVisibility();
  }

  void _setRouteVisible(bool value) {
    if (!isAlive || _routeVisible == value) return;
    _routeVisible = value;
    _routeVisibleSignal.value = value;
    if (value) {
      _guard('onRouteVisible', onRouteVisible);
    } else {
      _guard('onRouteHidden', onRouteHidden);
    }
    _updateVisibility();
  }

  void _updateVisibility() {
    final visible = _routeVisible && _appInForeground;
    if (!isAlive || _visible == visible) return;
    _visible = visible;
    _visibleSignal.value = visible;
    if (visible) {
      _guard('onVisible', onVisible);
    } else {
      _guard('onInvisible', onInvisible);
    }
  }

  void _dispatch(String name, VoidCallback callback) {
    if (!isAlive) return;
    _guard(name, callback);
  }

  void _guard(String name, VoidCallback callback) {
    try {
      callback();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, name);
    }
  }

  void _reportError(Object error, StackTrace stackTrace, String where) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'vm',
        context: ErrorDescription('in $runtimeType.$where'),
      ),
    );
  }

  @override
  String toString() => '$runtimeType($_state)';
}
