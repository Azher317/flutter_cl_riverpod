import 'dart:io';

import 'package:flutter/widgets.dart';

/// One form field as `FormChanges` and `FormDraft` see it: something to
/// listen to, a JSON value to compare and save, and a way to put a saved
/// value back.
///
/// ```dart
/// final fields = {
///   'name': DraftField.text(nameController),
///   'date': DraftField.value(dateNotifier,
///       toJson: (d) => d?.toIso8601String(),
///       fromJson: (j) => j == null ? null : DateTime.parse(j as String)),
///   'photo': DraftField.file(photoNotifier,
///       path: (f) => f.path, fromPath: CroppedFile.new),
/// };
/// ```
sealed class DraftField {
  const DraftField();

  /// A text field's controller.
  const factory DraftField.text(TextEditingController controller) =
      _TextDraftField;

  /// A picked value (a date, an option, a switch). [toJson] and [fromJson]
  /// default to the value itself: enough for `String`, `num`, `bool`.
  static DraftField value<T>(
    ValueNotifier<T> notifier, {
    Object? Function(T value)? toJson,
    T Function(Object? json)? fromJson,
  }) => _ValueDraftField<T>(notifier, toJson, fromJson);

  /// A picked file (a photo): saved by its [path], never its bytes, and
  /// only when it is at most [maxBytes]. When the draft comes back, a file
  /// that is gone leaves the field empty.
  static DraftField file<T extends Object>(
    ValueNotifier<T?> notifier, {
    required String Function(T file) path,
    required T Function(String path) fromPath,
    int maxBytes = maxFileBytes,
  }) => _FileDraftField<T>(notifier, path, fromPath, maxBytes);

  /// The largest file a draft keeps by default (10 MB).
  static const int maxFileBytes = 10 * 1024 * 1024;

  /// Notifies when the field changes.
  Listenable get listenable;

  /// The field's value as JSON, to compare.
  Object? read();

  /// The field's value as JSON, to save; `null` when it must not be kept.
  Object? forDraft() => read();

  /// Puts a saved value back.
  void write(Object? json);
}

final class _TextDraftField extends DraftField {
  const _TextDraftField(this.controller);

  final TextEditingController controller;

  @override
  Listenable get listenable => controller;

  @override
  Object? read() => controller.text;

  @override
  void write(Object? json) => controller.text = json as String? ?? '';
}

final class _ValueDraftField<T> extends DraftField {
  const _ValueDraftField(this.notifier, this.toJson, this.fromJson);

  final ValueNotifier<T> notifier;
  final Object? Function(T value)? toJson;
  final T Function(Object? json)? fromJson;

  @override
  Listenable get listenable => notifier;

  @override
  Object? read() => toJson?.call(notifier.value) ?? notifier.value;

  @override
  void write(Object? json) =>
      notifier.value = fromJson?.call(json) ?? json as T;
}

final class _FileDraftField<T extends Object> extends DraftField {
  const _FileDraftField(this.notifier, this.path, this.fromPath, this.maxBytes);

  final ValueNotifier<T?> notifier;
  final String Function(T file) path;
  final T Function(String path) fromPath;
  final int maxBytes;

  @override
  Listenable get listenable => notifier;

  @override
  Object? read() => switch (notifier.value) {
    final file? => path(file),
    null => null,
  };

  @override
  Object? forDraft() {
    final at = read() as String?;
    if (at == null) return null;
    final file = File(at);
    return file.existsSync() && file.lengthSync() <= maxBytes ? at : null;
  }

  @override
  void write(Object? json) {
    final at = json as String?;
    notifier.value = at != null && File(at).existsSync() ? fromPath(at) : null;
  }
}
