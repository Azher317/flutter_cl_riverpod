import 'package:app/core/forms/draft_field.dart';
import 'package:app/core/forms/form_changes.dart';
import 'package:app/core/forms/form_draft.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/storage/draft_store.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Whether the form differs from what it opened with, for
/// `UnsavedChangesScope(hasChanges: …)`. Rebuilds when it flips.
/// [fields] is read once: pass the form's controllers and notifiers.
FormChanges useFormChanges(Map<String, DraftField> fields) {
  final changes = useMemoized(() => FormChanges(fields));
  useEffect(() => changes.dispose, [changes]);
  useListenable(changes);
  return changes;
}

/// A long form's draft ([FormDraft]) for the signed-in user (a guest's
/// own otherwise). Rebuilds when it changes (offered, has changes).
/// [id] names the form in the store, unique in the app (`orders.new`).
/// [fields] is read once: pass the form's controllers and notifiers.
FormDraft useFormDraft(
  WidgetRef ref, {
  required String id,
  required Map<String, DraftField> fields,
}) {
  final store = ref.watch(draftStoreProvider);
  final userId = ref.watch(currentUserProvider)?.id ?? DraftStore.guest;
  final draft = useMemoized(
    () => FormDraft(store: store, userId: userId, id: id, fields: fields),
    [store, userId, id],
  );
  useEffect(() => draft.dispose, [draft]);
  useListenable(draft);
  return draft;
}
