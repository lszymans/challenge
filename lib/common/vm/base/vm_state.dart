/// The lifecycle stage of a `ViewModel`.
///
/// Transitions always follow this order:
/// `initial -> created -> ready -> disposed`
/// (`ready` may be skipped if the widget is removed before the first frame).
enum VmState {
  /// Created by its constructor, not yet attached to the widget tree.
  initial,

  /// `onCreate()` was called - the ViewModel is attached to the widget tree.
  created,

  /// `onReady()` was called - the first frame has been rendered.
  ready,

  /// `onDispose()` was called - the ViewModel must no longer be used.
  disposed;

  bool get isAlive => this == created || this == ready;
}
