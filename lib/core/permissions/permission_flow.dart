import 'dart:async';

import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/permissions/permission_ask_log.dart';
import 'package:app/core/permissions/permission_service.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/overlay/app_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How much a feature needs a permission. Decided per permission by the app
/// owner, never by the developer or an agent alone (docs/guides/permissions.md).
enum PermissionNeed {
  /// The feature has another way (type the code, pick an address). Refusing
  /// is fine: the screen shows that other way. Never asks twice in a row.
  optional,

  /// The feature can't work without it (e.g. a camera-only scanner). Still
  /// never forced by the OS: the user can refuse, and only this feature
  /// stays unavailable; the explanation says so plainly.
  required,
}

/// Asks for [permission] the way Apple and Google require, and returns
/// whether the feature may go on. Call it at the moment the feature needs it
/// (a tap), never on launch.
///
/// - **Granted** (or iOS **limited**, e.g. some photos): `true`, nothing shown.
/// - **Not decided yet**:
///   - iOS: straight to the system prompt. With [explainFirst], first a
///     one-button explanation ([reason] + **Continue**) that always leads to
///     the prompt: Apple forbids a "Not now" before it (App Store Review
///     Guideline 5.1.1(iv)).
///   - Android: the system prompt, preceded by our rationale ([reason],
///     **No thanks** / **Continue**) only when Android says a rationale
///     should be shown (the user said no once before).
///   A "no" in the system prompt is respected: no second dialog now.
/// - **Refused for good** (both platforms; on Android, also a "no" Android
///   no longer prompts for): [withoutIt] (what doesn't work) with
///   **Open Settings** / Cancel. Back from Settings, the status is read again
///   and that answer is returned.
/// - **Restricted** (parental controls, a managed device): a message only;
///   Settings can't change it, so no Settings button.
///
/// `false` means: show the feature's alternative ([PermissionNeed.optional])
/// or leave it unavailable with a short note ([PermissionNeed.required]).
/// Never blocks the rest of the app, never loops.
Future<bool> ensurePermission(
  BuildContext context,
  WidgetRef ref,
  AppPermission permission, {
  required String reason,
  required String withoutIt,
  PermissionNeed need = PermissionNeed.optional,
  bool explainFirst = false,
}) async {
  final service = ref.read(permissionServiceProvider);
  final askLog = ref.read(permissionAskLogProvider);
  final l10n = context.l10n;
  final android = defaultTargetPlatform == TargetPlatform.android;

  var status = await service.status(permission);
  if (_allowed(status)) return true;

  var rationale = false;
  if (status == AppPermissionStatus.denied && android) {
    rationale = await service.shouldShowRationale(permission);
    // Android reports a "don't ask again" as plain denied until the next
    // request. Asked before and no rationale wanted: refused for good.
    if (!rationale && askLog.wasAsked(permission)) {
      status = AppPermissionStatus.permanentlyDenied;
    }
  }
  if (!context.mounted) return false;

  final title = need == PermissionNeed.required
      ? l10n.permissionRequiredTitle
      : l10n.permissionTitle;

  switch (status) {
    case AppPermissionStatus.granted || AppPermissionStatus.limited:
      return true;

    case AppPermissionStatus.denied:
      if (android && rationale) {
        final proceed = await _choose(
          context,
          title: title,
          body: reason,
          cancel: l10n.permissionNoThanks,
          confirm: l10n.permissionContinue,
        );
        if (!proceed) return false;
      } else if (!android && explainFirst) {
        await _inform(
          context,
          title: title,
          body: reason,
          button: l10n.permissionContinue,
        );
      }
      await askLog.markAsked(permission);
      return _allowed(await service.request(permission));

    case AppPermissionStatus.permanentlyDenied:
      final open = await _choose(
        context,
        title: l10n.permissionDeniedTitle,
        body: '$withoutIt\n\n${l10n.permissionDeniedBody}',
        cancel: l10n.cancel,
        confirm: l10n.permissionOpenSettings,
      );
      if (!open) return false;
      final cameBack = ref.read(appLifecycleProvider).nextResume();
      if (!await service.openSettings()) return false;
      await cameBack;
      return _allowed(await service.status(permission));

    case AppPermissionStatus.restricted:
      await _inform(
        context,
        title: l10n.permissionRestrictedTitle,
        body: '$withoutIt\n\n${l10n.permissionRestrictedBody}',
        button: l10n.ok,
      );
      return false;
  }
}

bool _allowed(AppPermissionStatus s) =>
    s == AppPermissionStatus.granted || s == AppPermissionStatus.limited;

/// Two choices: [cancel] (plain) and [confirm]. `true` only on [confirm].
Future<bool> _choose(
  BuildContext context, {
  required String title,
  required String body,
  required String cancel,
  required String confirm,
}) => showConfirmDialog(
  context,
  title: title,
  message: body,
  cancelLabel: cancel,
  confirmLabel: confirm,
);

/// One button, no way around it: [button] always continues.
Future<void> _inform(
  BuildContext context, {
  required String title,
  required String body,
  required String button,
}) => showInfoDialog(context, title: title, message: body, buttonLabel: button);
