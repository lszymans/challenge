part of 'view_model.dart';

/// A single global [AppLifecycleListener] that forwards app state changes
/// to every alive ViewModel.
///
/// The listener is created when the first ViewModel registers and disposed
/// when the last one is destroyed.
class _VmLifecycleDispatcher {
  _VmLifecycleDispatcher._();

  static final _VmLifecycleDispatcher instance = _VmLifecycleDispatcher._();

  final Set<ViewModel> _viewModels = {};
  AppLifecycleListener? _listener;

  void register(ViewModel vm) {
    vm._initAppState(WidgetsBinding.instance.lifecycleState);
    _viewModels.add(vm);
    _listener ??= AppLifecycleListener(
      onShow: () => _forEach((vm) => vm._setAppInForeground(true)),
      onHide: () => _forEach((vm) => vm._setAppInForeground(false)),
      onResume: () => _forEach((vm) => vm._dispatch('onAppResumed', vm.onAppResumed)),
      onInactive: () => _forEach((vm) => vm._dispatch('onAppInactive', vm.onAppInactive)),
      onPause: () => _forEach((vm) => vm._dispatch('onAppPaused', vm.onAppPaused)),
      onRestart: () => _forEach((vm) => vm._dispatch('onAppRestarted', vm.onAppRestarted)),
      onDetach: () => _forEach((vm) => vm._dispatch('onAppDetached', vm.onAppDetached)),
      onStateChange: (state) => _forEach(
        (vm) => vm._dispatch('onAppLifecycleChanged', () => vm.onAppLifecycleChanged(state)),
      ),
    );
  }

  void unregister(ViewModel vm) {
    _viewModels.remove(vm);
    if (_viewModels.isEmpty) {
      _listener?.dispose();
      _listener = null;
    }
  }

  void _forEach(void Function(ViewModel vm) action) {
    // Iterate over a copy - a callback may create or destroy other ViewModels.
    for (final vm in _viewModels.toList(growable: false)) {
      action(vm);
    }
  }
}
