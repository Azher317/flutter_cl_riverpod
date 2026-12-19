import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// The one way to open a custom dialog (`bin/check_arch.sh` blocks a raw
/// `showDialog` in features). A yes/no question or a one-button message is
/// [showConfirmDialog] / [showInfoDialog], which follow the platform. Opens on the root navigator, so it covers the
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

/// A yes/no question, drawn the platform's way: an iOS alert on iPhone and
/// iPad, a Material dialog elsewhere. Returns `true` only when the user
/// confirms. [cancelLabel] defaults to "Cancel" and is always a plain
/// button; [destructive] draws only the confirm button in the error colour
/// (iOS: its red destructive action).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final confirmed = await showAdaptiveDialog<bool>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: <Widget>[
        _action(
          context,
          label: cancelLabel ?? context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        _action(
          context,
          label: confirmLabel,
          onPressed: () => Navigator.of(context).pop(true),
          destructive: destructive,
          main: true,
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A message with one button ([buttonLabel], default "OK") and no other way
/// out: a tap outside or back doesn't close it. For a step that must be read
/// and always leads on (the iOS permission explanation). Platform-drawn like
/// [showConfirmDialog].
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? buttonLabel,
}) => showAdaptiveDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => PopScope(
    canPop: false,
    child: AlertDialog.adaptive(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: <Widget>[
        _action(
          context,
          label: buttonLabel ?? context.l10n.ok,
          onPressed: () => Navigator.of(context).pop(),
          main: true,
        ),
      ],
    ),
  ),
);

/// One dialog button: iOS's own action on Apple platforms (bold when [main],
/// red when [destructive]); elsewhere a text button, in the error colour
/// only when [destructive].
Widget _action(
  BuildContext context, {
  required String label,
  required VoidCallback onPressed,
  bool destructive = false,
  bool main = false,
}) => switch (Theme.of(context).platform) {
  TargetPlatform.iOS || TargetPlatform.macOS => CupertinoDialogAction(
    onPressed: onPressed,
    isDefaultAction: main && !destructive,
    isDestructiveAction: destructive,
    child: Text(label),
  ),
  _ => TextButton(
    onPressed: onPressed,
    style: destructive
        ? TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          )
        : null,
    child: Text(label),
  ),
};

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
