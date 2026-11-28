/// State management built on ViewModel + signals + provider.
///
/// Import this file instead of the individual files in this directory.
library;

export 'package:provider/provider.dart' show ReadContext, WatchContext;
// Global creators are hidden - inside a ViewModel use createSignal /
// createComputed / createEffect, which are disposed together with the VM.
export 'package:signals/signals_flutter.dart' hide computed, effect, signal;

export 'view_model.dart';
export 'vm_event.dart';
export 'vm_route_observer.dart';
export 'vm_state.dart';
