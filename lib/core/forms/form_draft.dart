import 'dart:async';

import 'package:app/core/forms/draft_field.dart';
import 'package:app/core/forms/form_changes.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/storage/draft_store.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:flutter/scheduler.dart';

/// A long form that keeps its fields on the device as the user types, so
/// leaving it (or Android ending the app) never loses the work.
///
/// - **Saves** the fields ([fields]) [Time.draftSave] after the last change;
///   a form with every field empty keeps no draft. Files by path only, up to
///   a size (`DraftField.file`).
/// - **Opening** with a saved draft offers it ([offered]):
///   `DraftRestoreBanner` asks "Restore draft?" with Restore ([restore]) /
///   Discard ([discard]). Nothing is saved over it until the user answers.
///   After Android ended the app on this form, `FormDraftScope` restores it
///   without asking ([restoreAfterBuild]).
/// - **Submitted:** call [clear].
/// - Kept per signed-in user ([DraftStore]); a manual sign-out deletes them,
///   a 401 keeps them.
///
/// Also tells whether the form has changes ([hasChanges]) for
/// `UnsavedChangesScope`. In a hook widget: `useFormDraft(ref, id:, fields:)`.
class FormDraft extends FormChanges {
  FormDraft({
    required DraftStore store,
    required String userId,
    required this.id,
    required Map<String, DraftField> fields,
  }) : _store = store,
       _userId = userId,
       super(fields) {
    _saved = store.read(userId, id);
  }

  /// The form's name in the store, unique in the app (`orders.new`).
  final String id;
  final DraftStore _store;
  final String _userId;

  ({Map<String, Object?> fields, DateTime savedAt})? _saved;
  Timer? _pending;
  /// Fields are being written by the draft itself (restore, clear): no save.
  bool _quiet = false;
  bool _disposed = false;

  /// Put back by itself after the first frame ([restoreAfterBuild]).
  bool _autoRestore = false;

  /// A saved draft is waiting for Restore or Discard.
  bool get offered => _saved != null && !_autoRestore;

  /// After Android ended the app on this form: the saved draft goes back
  /// into the fields once the form is built (a field can't change while it
  /// is being built), and is never offered.
  void restoreAfterBuild() {
    if (_saved == null) return;
    _autoRestore = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _autoRestore = false;
      if (!_disposed) restore();
    });
  }

  /// When the offered draft was saved.
  DateTime? get savedAt => _saved?.savedAt;

  /// Puts the offered draft's fields back.
  void restore() {
    final saved = _saved;
    if (saved == null) return;
    _saved = null;
    _quiet = true;
    for (final MapEntry(:key, :value) in fields.entries) {
      if (saved.fields.containsKey(key)) value.write(saved.fields[key]);
    }
    _quiet = false;
    onFieldChanged();
    notifyListeners();
  }

  /// Deletes the offered draft; the form keeps what it shows.
  void discard() {
    if (_saved == null) return;
    _saved = null;
    unawaited(_run(_store.remove(_userId, id)));
    _save();
    notifyListeners();
  }

  /// The form was sent (or its changes thrown away): delete the draft, and
  /// count what it shows as unchanged.
  Future<void> clear() async {
    _pending?.cancel();
    _pending = null;
    _saved = null;
    // Counting the fields as unchanged is no edit: nothing to save.
    _quiet = true;
    markUnchanged();
    _quiet = false;
    await _run(_store.remove(_userId, id));
  }

  @override
  void onFieldChanged() {
    super.onFieldChanged();
    if (_quiet || offered || _disposed) return;
    _pending?.cancel();
    _pending = Timer(Time.draftSave, _save);
  }

  void _save() {
    _pending?.cancel();
    _pending = null;
    final values = {
      for (final MapEntry(:key, :value) in fields.entries)
        key: value.forDraft(),
    };
    final empty = values.values.every((v) => v == null || v == '');
    unawaited(
      _run(
        empty ? _store.remove(_userId, id) : _store.save(_userId, id, values),
      ),
    );
  }

  Future<void> _run(Future<void> write) async {
    try {
      await write;
    } on Object catch (e, s) {
      AppLogger.handle(e, s, 'Draft: not saved');
    }
  }

  /// A save still waiting is written now: the page closed without a submit
  /// or a discard (a sign-out after a 401 replaced it, say).
  @override
  void dispose() {
    if (_pending != null) _save();
    _disposed = true;
    super.dispose();
  }
}
