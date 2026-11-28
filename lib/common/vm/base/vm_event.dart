import 'dart:async';

import 'package:flutter/widgets.dart';

/// A one-shot event emitted by a ViewModel to the UI
/// (navigation, snackbar, dialog, etc.).
///
/// Unlike a signal it holds no state, so a widget rebuild won't fire
/// the event again. Events emitted while nobody is listening are dropped.
///
/// Created via `ViewModel.createEvent<T>()`, so it is closed automatically
/// together with the ViewModel.
class VmEvent<T> {
  final StreamController<T> _controller = StreamController<T>.broadcast(
    sync: true,
  );

  Stream<T> get stream => _controller.stream;

  bool get isClosed => _controller.isClosed;

  /// Emits an event. No-op once closed.
  void emit(T value) {
    if (_controller.isClosed) return;
    _controller.add(value);
  }

  void close() => unawaited(_controller.close());
}

/// Convenience alias for events without a payload.
typedef VmSignalEvent = VmEvent<void>;

extension VmSignalEventX on VmEvent<void> {
  void fire() => emit(null);
}

/// Listens to a [VmEvent] and calls [onEvent] with the current `BuildContext`.
///
/// ```dart
/// VmEventListener<String>(
///   event: context.read<AuthVm>().errorEvent,
///   onEvent: (context, message) => AppSnackBar.show(context, message),
///   child: ...,
/// )
/// ```
class VmEventListener<T> extends StatefulWidget {
  const VmEventListener({
    super.key,
    required this.event,
    required this.onEvent,
    required this.child,
  });

  final VmEvent<T> event;
  final void Function(BuildContext context, T value) onEvent;
  final Widget child;

  @override
  State<VmEventListener<T>> createState() => _VmEventListenerState<T>();
}

class _VmEventListenerState<T> extends State<VmEventListener<T>> {
  StreamSubscription<T>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant VmEventListener<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.event, widget.event)) {
      unawaited(_subscription?.cancel());
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription = widget.event.stream.listen((value) {
      if (mounted) widget.onEvent(context, value);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
