import 'package:app/core/errors/failures.dart';
import 'package:app/core/messaging/failure_messenger.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/state_ui/state_message.dart';
import 'package:flutter/material.dart';

/// The full-screen error for content that failed to load, with Retry.
///
/// A [Failure] shows its own message (`localizeFailure`: offline reads
/// differently from a server error); any other error shows the generic one.
/// Screens get it through `AppAsyncView`.
class DefaultErrorWidget extends StatelessWidget {
  const DefaultErrorWidget(
    this.error,
    this.stackTrace, {
    super.key,
    this.onRetry,
    this.title,
    this.retryLabel,
  });

  final Object error;
  final StackTrace stackTrace;
  final VoidCallback? onRetry;

  /// The screen's own error text; when null, the failure's own message (or
  /// the generic one).
  final String? title;

  /// The retry button's text; "Retry" when null.
  final String? retryLabel;

  /// What the user reads for [error]: a [Failure]'s own localized message,
  /// otherwise the generic one.
  static String messageFor(BuildContext context, Object error) {
    final text = error is Failure ? context.localizeFailure(error) : '';
    return text.isEmpty ? context.l10n.defaultErrorMessage : text;
  }

  @override
  Widget build(BuildContext context) {
    return StateMessage(
      icon: Icons.error_outline,
      iconColor: context.colorScheme.error,
      title: title ?? messageFor(context, error),
      action: onRetry == null
          ? null
          : FilledButton(
              onPressed: onRetry,
              child: Text(retryLabel ?? context.l10n.retry),
            ),
    );
  }
}
