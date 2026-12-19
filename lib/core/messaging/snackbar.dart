import 'dart:async';
import 'dart:math' as math;

import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/material.dart';

enum MessageType { success, error, warning, info }

/// The app's snackbars: calm, short, and never gone before the user can act.
///
/// - Text only (no leading icon), at most 2 lines; the colour says the kind.
/// - **With an action** ("Retry", "Open", "Undo") it stays until the user taps
///   the action or swipes it away: a message that asks for a decision never
///   disappears on its own.
/// - **Without an action** it hides after [Time.message] (4 s), longer for
///   long text, up to [Time.messageMax] (10 s): [durationFor].
/// - One at a time: a new message replaces the one on screen.
class AppMessenger {
  const AppMessenger._();

  static final key = GlobalKey<ScaffoldMessengerState>();

  /// Shows [text]; see the class doc for how long it stays.
  static void show(
    String? text, {
    MessageType type = MessageType.info,
    SnackBarAction? action,
  }) {
    if (text == null || text.isEmpty) return;
    _show(text, type: type, action: action);
  }

  /// How long a snackbar without an action stays: 4 s, plus a second per
  /// 20 characters past 60, never more than 10 s.
  static Duration durationFor(String text) {
    final extra = math.max(0, text.length - Time.messageShortChars);
    final seconds = (extra / Time.messageCharsPerSecond).ceil();
    final total = Time.message + Duration(seconds: seconds);
    return total > Time.messageMax ? Time.messageMax : total;
  }

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _show(
    String text, {
    required MessageType type,
    SnackBarAction? action,
  }) {
    final state = key.currentState;
    final context = key.currentContext;
    if (state == null || context == null) return null;

    final scheme = context.colorScheme;
    final status = context.appStatusColors;
    final (Color bg, Color fg) = switch (type) {
      MessageType.success => (status.success, status.onSuccess),
      MessageType.error => (scheme.error, scheme.onError),
      MessageType.warning => (status.warning, status.onWarning),
      MessageType.info => (status.info, status.onInfo),
    };

    state.removeCurrentSnackBar();
    return state.showSnackBar(
      SnackBar(
        // Behaviour, elevation, insets and shape come from `snackBarTheme`;
        // only what varies per MessageType is set here.
        backgroundColor: bg,
        duration: durationFor(text),
        // With an action: stays until acted on or dismissed.
        persist: action != null,
        action: action,
        // A message that stays gets a close button too: swiping isn't the
        // only way out (screen readers, switch access).
        showCloseIcon: action != null,
        padding: const EdgeInsetsDirectional.only(
          start: Insets.medium,
          top: 14,
          bottom: 14,
        ),
        dismissDirection: DismissDirection.horizontal,
        content: CustomText(
          text,
          maxLines: 2,
          // Weight and height come from the theme's contentTextStyle; only
          // the per-type foreground is applied here.
          color: fg,
        ),
      ),
    );
  }
}

/// For an action the user can take back (delete, archive, remove from a
/// list): the screen shows the result **at once**, and this shows [message]
/// with **Undo**.
///
/// - Undo tapped: [onUndo] runs (put the item back); nothing was sent.
/// - Closed any other way (swiped away, replaced by the next message):
///   [onCommit] runs, which is when the request goes to the server.
///
/// Completes with `true` when committed, `false` when undone. With no
/// messenger on screen (a test without one) it commits at once. The soft
/// delete pattern: docs/guides/widgets.md "Undo".
Future<bool> showUndoSnackbar(
  String message, {
  required VoidCallback onUndo,
  VoidCallback? onCommit,
}) async {
  final context = AppMessenger.key.currentContext;
  var undone = false;
  final controller = context == null
      ? null
      : AppMessenger._show(
          message,
          type: MessageType.info,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () {
              if (undone) return;
              undone = true;
              onUndo();
            },
          ),
        );
  if (controller != null) await controller.closed;
  if (undone) return false;
  onCommit?.call();
  return true;
}
