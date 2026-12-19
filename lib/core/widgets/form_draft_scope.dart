import 'package:app/core/forms/form_draft.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/material.dart';

/// Puts a [FormDraft] under its form: [DraftRestoreBanner] reads it, and
/// after Android ended the app on this form (process death) the draft
/// comes back by itself, without the banner, the same as the page around
/// it (route restoration).
///
/// Opened afresh (not restored), a saved draft waits for the user's answer
/// in [DraftRestoreBanner].
class FormDraftScope extends StatefulWidget {
  const FormDraftScope({super.key, required this.draft, required this.child});

  final FormDraft draft;
  final Widget child;

  /// The nearest scope's draft; rebuilds the caller when it changes.
  static FormDraft? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DraftNotifier>()?.notifier;

  @override
  State<FormDraftScope> createState() => _FormDraftScopeState();
}

class _FormDraftScopeState extends State<FormDraftScope> with RestorationMixin {
  /// Set once the form has been open: found already set when restoring,
  /// the app was ended on this form.
  final RestorableBool _wasOpen = RestorableBool(false);

  @override
  String get restorationId => 'form_draft.${widget.draft.id}';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_wasOpen, 'open');
    if (initialRestore && _wasOpen.value) widget.draft.restoreAfterBuild();
    _wasOpen.value = true;
  }

  @override
  void dispose() {
    _wasOpen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _DraftNotifier(notifier: widget.draft, child: widget.child);
}

class _DraftNotifier extends InheritedNotifier<FormDraft> {
  const _DraftNotifier({required super.notifier, required super.child});
}

/// "Restore draft?" with Restore / Discard, shown while the form's
/// [FormDraft] offers a saved draft; nothing otherwise. Put it first in the
/// form, under a [FormDraftScope].
class DraftRestoreBanner extends StatelessWidget {
  const DraftRestoreBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = FormDraftScope.maybeOf(context);
    if (draft == null || !draft.offered) return const SizedBox.shrink();
    return MaterialBanner(
      leading: const Icon(Icons.history),
      content: Text(context.l10n.restoreDraftTitle),
      actions: [
        TextButton(onPressed: draft.discard, child: Text(context.l10n.discard)),
        TextButton(
          onPressed: draft.restore,
          child: Text(context.l10n.restoreDraft),
        ),
      ],
    );
  }
}
