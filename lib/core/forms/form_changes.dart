import 'dart:convert';

import 'package:app/core/forms/draft_field.dart';
import 'package:flutter/foundation.dart';

/// Whether a form differs from what it opened with: feed [hasChanges] to
/// `UnsavedChangesScope`. Notifies when [hasChanges] flips.
///
/// Use `useFormChanges(fields)` in a hook widget; `FormDraft` (a long form
/// that keeps a draft) does the same and more.
class FormChanges extends ChangeNotifier {
  FormChanges(this.fields) {
    _baseline = _snapshot();
    for (final field in fields.values) {
      field.listenable.addListener(onFieldChanged);
    }
  }

  final Map<String, DraftField> fields;

  late String _baseline;
  bool _hasChanges = false;

  /// The form differs from what it opened with (or from the last
  /// [markUnchanged]).
  bool get hasChanges => _hasChanges;

  String _snapshot() => jsonEncode({
    for (final MapEntry(:key, :value) in fields.entries) key: value.read(),
  });

  /// A field changed.
  @protected
  void onFieldChanged() {
    final changed = _snapshot() != _baseline;
    if (changed == _hasChanges) return;
    _hasChanges = changed;
    notifyListeners();
  }

  /// The form's current values count as "unchanged" (after a successful
  /// submit on a screen that stays open).
  void markUnchanged() {
    _baseline = _snapshot();
    onFieldChanged();
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.listenable.removeListener(onFieldChanged);
    }
    super.dispose();
  }
}
