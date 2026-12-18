import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/state_ui/state_message.dart';
import 'package:flutter/material.dart';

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

  /// The screen's own error text; the generic message when null.
  final String? title;

  /// The retry button's text; "Retry" when null.
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return StateMessage(
      icon: Icons.error_outline,
      iconColor: context.colorScheme.error,
      title: title ?? context.l10n.defaultErrorMessage,
      action: onRetry == null
          ? null
          : FilledButton(
              onPressed: onRetry,
              child: Text(retryLabel ?? context.l10n.retry),
            ),
    );
  }
}
