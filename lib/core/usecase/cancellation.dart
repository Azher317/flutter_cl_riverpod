import 'dart:async';

/// A request's "the screen is gone" signal, pure Dart so the domain layer can
/// pass it along (rule 4): a provider makes one with `ref.cancelToken()`,
/// hands it through use case → repository → data source → `ApiConsumer`,
/// and `DioConsumer` turns it into Dio's own cancel token.
///
/// A cancelled call ends as the silent `CancelledFailure`: no error shown,
/// nothing logged at error level.
final class Cancellation {
  final _done = Completer<void>();

  /// Whether [cancel] has been called.
  bool get isCancelled => _done.isCompleted;

  /// Completes when [cancel] is called.
  Future<void> get whenCancelled => _done.future;

  /// Cancels the request; calling it again does nothing.
  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }
}
