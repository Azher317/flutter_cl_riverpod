// Rules for a long form's draft (lib/core/forms/form_draft.dart,
// lib/core/widgets/form_draft_scope.dart, lib/core/storage/draft_store.dart):
// the fields are saved half a second after the last change; reopening offers
// "Restore draft?" (Restore / Discard); sending the form deletes it; an empty
// form keeps none; photos are kept by path and only up to a size; drafts are
// the signed-in user's own, a manual sign-out deletes them and a 401 keeps
// them; after Android ends the app on the form, it comes back filled.
import 'dart:io';

import 'package:app/core/forms/draft_field.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/storage/draft_store.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/utils/hooks/use_form_draft.dart';
import 'package:app/core/widgets/form_draft_scope.dart';
import 'package:app/core/widgets/unsaved_changes_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _en = lookupAppLocalizations(const Locale('en'));

const _formId = 'orders.new';

Finder get banner => find.text(_en.restoreDraftTitle);

UserEntity _user(String id) => UserEntity(
  id: id,
  role: 0,
  name: 'n',
  phone: '07700000001',
  createdAt: '2026-01-01',
);

/// The form as docs/guides/widgets.md "Form with a draft" shows it.
class _OrderForm extends HookConsumerWidget {
  const _OrderForm();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = useTextEditingController();
    final draft = useFormDraft(
      ref,
      id: _formId,
      fields: {'notes': DraftField.text(notes)},
    );
    return FormDraftScope(
      draft: draft,
      child: UnsavedChangesScope(
        hasChanges: draft.hasChanges,
        onDiscard: draft.clear,
        child: Scaffold(
          body: Column(
            children: [
              const DraftRestoreBanner(),
              TextField(controller: notes),
              TextButton(
                // The server accepted it.
                onPressed: draft.clear,
                child: const Text('send'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Home with a button to the form, so the form can be left and reopened.
class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) => MaterialApp(
    restorationScopeId: 'app',
    locale: const Locale('en'),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).restorablePush(_formRoute),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

/// Found again by the VM after the restart (restorablePush).
@pragma('vm:entry-point')
Route<void> _formRoute(BuildContext context, Object? _) =>
    MaterialPageRoute<void>(builder: (_) => const _OrderForm());

void main() {
  late SharedPreferences prefs;
  late DraftStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = DraftStore(prefs);
  });

  Future<void> pumpApp(WidgetTester tester, {String userId = '1'}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUserProvider.overrideWithValue(_user(userId)),
        ],
        child: const RootRestorationScope(restorationId: 'root', child: _App()),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Object? savedNotes({String userId = '1'}) =>
      store.read(userId, _formId)?.fields['notes'];

  testWidgets('typing saves the draft half a second after the last key', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'two boxes');
    await tester.pump(const Duration(milliseconds: 400));
    expect(savedNotes(), isNull);
    await tester.pump(const Duration(milliseconds: 100));
    expect(savedNotes(), 'two boxes');
  });

  testWidgets('reopened: "Restore draft?"; Restore fills the form, and back '
      'then asks before leaving', (tester) async {
    await store.save('1', _formId, {'notes': 'two boxes'});
    await pumpApp(tester);
    expect(banner, findsOneWidget);
    expect(find.text('two boxes'), findsNothing);

    await tester.tap(find.text(_en.restoreDraft));
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
    expect(find.text('two boxes'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_en.discardChangesTitle), findsOneWidget);
  });

  testWidgets('reopened: Discard deletes the draft and keeps the form empty', (
    tester,
  ) async {
    await store.save('1', _formId, {'notes': 'two boxes'});
    await pumpApp(tester);
    await tester.tap(find.text(_en.discard));
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
    expect(find.text('two boxes'), findsNothing);
    expect(store.read('1', _formId), isNull);
  });

  testWidgets('sending the form deletes the draft; back then leaves at once', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'two boxes');
    await tester.pump(const Duration(seconds: 1));
    expect(savedNotes(), 'two boxes');

    await tester.tap(find.text('send'));
    await tester.pump(const Duration(seconds: 1));
    expect(store.read('1', _formId), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a form emptied again keeps no draft', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'two boxes');
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(seconds: 1));
    expect(store.read('1', _formId), isNull);
  });

  testWidgets("drafts are each user's own: never offered to another", (
    tester,
  ) async {
    await store.save('1', _formId, {'notes': 'two boxes'});
    await pumpApp(tester, userId: '2');
    expect(banner, findsNothing);

    // What this user types is theirs, and leaves the first user's alone.
    await tester.enterText(find.byType(TextField), 'one crate');
    await tester.pump(const Duration(seconds: 1));
    expect(savedNotes(userId: '2'), 'one crate');
    expect(savedNotes(), 'two boxes');
  });

  testWidgets('after Android ends the app on the form, it reopens filled, '
      'without asking', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'two boxes');
    await tester.pump(const Duration(seconds: 1));

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('two boxes'), findsOneWidget);
    expect(banner, findsNothing);
  });

  group('photos', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('draft_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    File photo(String name, int bytes) =>
        File('${dir.path}/$name')..writeAsBytesSync(List.filled(bytes, 1));

    DraftField field(ValueNotifier<File?> n) => DraftField.file<File>(
      n,
      path: (f) => f.path,
      fromPath: File.new,
      maxBytes: 1000,
    );

    test('a photo is kept by its path', () {
      final small = photo('small.jpg', 500);
      expect(field(ValueNotifier(small)).forDraft(), small.path);
    });

    test('a photo over the size limit is not kept', () {
      expect(field(ValueNotifier(photo('big.jpg', 1001))).forDraft(), isNull);
    });

    test('a photo that is gone comes back as an empty field', () {
      final notifier = ValueNotifier<File?>(null);
      field(notifier).write('${dir.path}/gone.jpg');
      expect(notifier.value, isNull);
      final kept = photo('kept.jpg', 10);
      field(notifier).write(kept.path);
      expect(notifier.value?.path, kept.path);
    });
  });

  group('sign-out', () {
    Future<ProviderContainer> signedIn() async {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionRepositoryProvider.overrideWithValue(_SignedIn()),
        ],
      )..listen(sessionProvider, (_, _) {});
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await store.save('1', _formId, {'notes': 'mine'});
      await store.save('2', _formId, {'notes': 'theirs'});
      return container;
    }

    test(
      "a manual sign-out deletes the user's drafts, no one else's",
      () async {
        final container = await signedIn();
        await container.read(sessionProvider.notifier).logout();
        expect(store.read('1', _formId), isNull);
        expect(store.read('2', _formId), isNotNull);
      },
    );

    test('a sign-out after a 401 keeps them', () async {
      final container = await signedIn();
      await container.read(sessionProvider.notifier).expire();
      expect(store.read('1', _formId), isNotNull);
    });
  });
}

class _SignedIn implements SessionRepository {
  @override
  bool get hasStoredSession => true;

  @override
  Future<AuthSessionEntity?> read() async =>
      AuthSessionEntity(token: 't', user: _user('1'));

  @override
  Future<void> persist(AuthSessionEntity session) async {}

  @override
  Future<void> clear() async {}
}
