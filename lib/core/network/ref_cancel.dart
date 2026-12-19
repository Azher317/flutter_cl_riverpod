import 'package:app/core/usecase/cancellation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

extension RefCancelX on Ref {
  /// A [Cancellation] that is cancelled when this provider is disposed (its
  /// screen left) or rebuilt (a watched value changed), so its request stops
  /// instead of finishing for nobody. One line in a provider or notifier:
  /// `useCase(params, cancelToken: ref.cancelToken())`.
  Cancellation cancelToken() {
    final cancellation = Cancellation();
    onDispose(cancellation.cancel);
    return cancellation;
  }
}
