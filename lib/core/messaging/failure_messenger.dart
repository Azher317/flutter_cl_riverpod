import 'package:app/core/errors/failures.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/widgets.dart';

/// Central `Failure` → user-facing message presentation. This is the UI-side
/// twin of `NetworkErrorMapper`: one place that turns a domain [Failure] into a
/// localized sentence, so every screen renders errors identically instead of
/// re-writing the switch. The network layer stays UI-free — nothing here is
/// called from an interceptor.
extension FailureX on BuildContext {
  /// The localized, user-facing message for [failure]: short, says what
  /// happened and what to do, never technical text.
  ///
  /// Only the "content" failures (bad request, forbidden, not found,
  /// conflict, validation: 400/403/404/409/422 and other 4xx) show the
  /// backend's own message when it sent one (already filtered by
  /// `ApiEnvelope`); every other kind always shows the app's own text, so a
  /// 5xx, a timeout or a parse error never leaks server or Dart text.
  /// A silent failure ([Failure.isSilent], a cancelled call) gives ''.
  /// The `switch` is exhaustive because [Failure] is sealed.
  String localizeFailure(Failure failure) {
    String pick(String serverMessage, String fallback) =>
        serverMessage.trim().isEmpty ? fallback : serverMessage;

    return switch (failure) {
      NetworkFailure(:final serverDown) =>
        serverDown ? l10n.serverUnreachable : l10n.noConnection,
      TimeoutFailure() => l10n.timeoutError,
      InvalidCredentialsFailure() => l10n.invalidCredentials,
      UnauthorizedFailure() => l10n.sessionExpired,
      ForbiddenFailure() => pick(failure.message, l10n.forbidden),
      NotFoundFailure() => pick(failure.message, l10n.notFound),
      BadRequestFailure() => pick(failure.message, l10n.badRequest),
      ConflictFailure() => pick(failure.message, l10n.conflict),
      ValidationFailure() => pick(failure.message, l10n.badRequest),
      UpdateRequiredFailure() => l10n.updateRequired,
      RateLimitedFailure(:final retryAfter) => _tryAgainIn(retryAfter),
      MaintenanceFailure() => l10n.maintenanceError,
      ServerFailure() => l10n.serverError,
      CancelledFailure() => '',
      UnknownFailure() => l10n.defaultErrorMessage,
      CacheFailure() => l10n.defaultErrorMessage,
    };
  }

  /// "Try again in 30 seconds / 5 minutes" (minutes rounded up), or "a little
  /// later" when the server didn't say.
  String _tryAgainIn(Duration? wait) {
    if (wait == null) return l10n.rateLimitedLater;
    final seconds = wait.inSeconds < 1 ? 1 : wait.inSeconds;
    if (seconds < 60) return l10n.rateLimitedSeconds(seconds);
    return l10n.rateLimitedMinutes((seconds / 60).ceil());
  }

  /// Shows [failure] as a snackbar via [AppMessenger]; nothing for a silent
  /// one (a cancelled call).
  void showFailure(Failure failure, {MessageType type = MessageType.error}) {
    if (failure.isSilent) return;
    AppMessenger.show(localizeFailure(failure), type: type);
  }

  /// Shows [failure] for a form, putting a server 422's field messages
  /// ([ValidationFailure.fieldErrors]) under their fields: returns them
  /// keyed by the form's own field, as [fields] maps a server name to it
  /// (`{'phoneNumber': _Field.phone}`). A message for a name the form
  /// doesn't have goes to the general message (a snackbar); with none of
  /// those, no snackbar: the fields say it. Any other failure is
  /// [showFailure] and returns `{}`. Pair with `useServerFieldErrors`.
  Map<F, String> showFailureOnFields<F>(
    Failure failure,
    Map<String, F> fields,
  ) {
    final placed = <F, String>{};
    final unplaced = <String>[];
    if (failure is ValidationFailure) {
      for (final MapEntry(:key, :value) in failure.fieldErrors.entries) {
        final field = fields[key];
        if (field == null) {
          unplaced.add(value);
        } else {
          placed[field] = value;
        }
      }
    }
    if (placed.isEmpty) {
      showFailure(failure);
    } else if (unplaced.isNotEmpty) {
      AppMessenger.show(unplaced.join('\n'), type: MessageType.error);
    }
    return placed;
  }
}
