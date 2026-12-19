import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/material.dart';

/// The one way to open a dialog (`bin/check_arch.sh` blocks a raw
/// `showDialog` in features). Opens on the root navigator, so it covers the
/// bottom bar too. `AlertDialog` is themed by `dialogTheme`.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: builder,
);

/// A yes/no question. Returns `true` only when the user confirms.
/// [cancelLabel] defaults to "Cancel"; [destructive] draws the confirm
/// button in the error colour.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final confirmed = await showAppDialog<bool>(
    context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel ?? context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: destructive
              ? TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A message with one button ([buttonLabel], default "OK") and no other way
/// out: a tap outside or back doesn't close it. For a step that must be read
/// and always leads on (the iOS permission explanation).
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? buttonLabel,
}) => showAppDialog<void>(
  context,
  barrierDismissible: false,
  builder: (context) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(buttonLabel ?? context.l10n.ok),
        ),
      ],
    ),
  ),
);

/// "Discard changes?" with Keep editing / Discard (destructive). Returns
/// `true` only when the user chooses Discard. Used by
/// `UnsavedChangesScope`; call it directly only for a custom close action.
Future<bool> showDiscardChangesDialog(BuildContext context) =>
    showConfirmDialog(
      context,
      title: context.l10n.discardChangesTitle,
      cancelLabel: context.l10n.keepEditing,
      confirmLabel: context.l10n.discard,
      destructive: true,
    );
