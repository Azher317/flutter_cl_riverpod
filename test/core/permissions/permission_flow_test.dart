// Permissions are asked the way Apple and Google require (UX step 9,
// decided 2026-12-19):
// - iOS: never a "Not now" before the system prompt (App Store Review
//   Guideline 5.1.1(iv)): the prompt straight away, or a one-button
//   explanation that always leads to it.
// - Android: our rationale (No thanks / Continue) only when Android says one
//   should be shown.
// - Refused for good, both platforms: what doesn't work + Open Settings, and
//   the answer read again on return. On Android a "don't ask again" reads as
//   plain denied; once asked, it must lead to Settings, not loop.
// - Restricted (parental controls, MDM): a message only, no Settings.
// - Granted or limited (some photos): the feature goes on, nothing shown.
import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/permissions/permission_flow.dart';
import 'package:app/core/permissions/permission_service.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeService implements PermissionService {
  _FakeService(
    this.current, {
    this.afterRequest = AppPermissionStatus.granted,
    this.rationale = false,
    this.afterSettings,
  });

  AppPermissionStatus current;
  final AppPermissionStatus afterRequest;
  bool rationale;
  final AppPermissionStatus? afterSettings;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<AppPermissionStatus> status(AppPermission permission) async => current;

  @override
  Future<AppPermissionStatus> request(AppPermission permission) async {
    requests++;
    return current = afterRequest;
  }

  @override
  Future<bool> shouldShowRationale(AppPermission permission) async =>
      rationale;

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    if (afterSettings case final s?) current = s;
    return true;
  }
}

// The language the app opens in, so the test runs whichever languages it ships.
final _locale = appDefaultLocale;
final _l10n = lookupAppLocalizations(_locale);
const _reason = 'To scan codes';
const _withoutIt = 'Without the camera, type the code instead.';

late AppLifecycle _lifecycle;

/// What the last tap's `ensurePermission` returns (top level, so a second
/// tap on the same app reads its own call).
late Future<bool> _result;

Future<Future<bool>> _tap(
  WidgetTester tester,
  _FakeService service, {
  bool explainFirst = false,
  bool pump = true,
}) async {
  if (pump) {
    final prefs = await SharedPreferences.getInstance();
    _lifecycle = AppLifecycle();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          permissionServiceProvider.overrideWithValue(service),
          sharedPreferencesProvider.overrideWithValue(prefs),
          appLifecycleProvider.overrideWithValue(_lifecycle),
        ],
        child: MaterialApp(
          locale: _locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => _result = ensurePermission(
                  context,
                  ref,
                  AppPermission.camera,
                  reason: _reason,
                  withoutIt: _withoutIt,
                  explainFirst: explainFirst,
                ),
                child: const Text('scan'),
              ),
            ),
          ),
        ),
      ),
    );
  }
  await tester.tap(find.text('scan'));
  await tester.pumpAndSettle();
  return _result;
}

/// A permission dialog is open (its body always carries the reason or
/// the "without it" text).
bool _dialogShown() =>
    find.textContaining(_reason).evaluate().isNotEmpty ||
    find.textContaining(_withoutIt).evaluate().isNotEmpty;

TargetPlatformVariant _on(TargetPlatform p) => TargetPlatformVariant.only(p);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group('${platform.name}:', () {

      testWidgets('granted: true, nothing shown, no prompt', (tester) async {
        final service = _FakeService(AppPermissionStatus.granted);
        final result = await _tap(tester, service);
        expect(_dialogShown(), isFalse);
        expect(await result, isTrue);
        expect(service.requests, 0);
      }, variant: _on(platform));

      testWidgets('limited (some photos): true, nothing shown', (
        tester,
      ) async {
        final service = _FakeService(AppPermissionStatus.limited);
        final result = await _tap(tester, service);
        expect(_dialogShown(), isFalse);
        expect(await result, isTrue);
      }, variant: _on(platform));

      testWidgets('not asked yet: straight to the system prompt', (
        tester,
      ) async {
        final service = _FakeService(AppPermissionStatus.denied);
        final result = await _tap(tester, service);
        expect(_dialogShown(), isFalse);
        expect(service.requests, 1);
        expect(await result, isTrue);
      }, variant: _on(platform));

      testWidgets('the system prompt answered with some photos (limited): '
          'true', (tester) async {
        final service = _FakeService(
          AppPermissionStatus.denied,
          afterRequest: AppPermissionStatus.limited,
        );
        expect(await (await _tap(tester, service)), isTrue);
        expect(_dialogShown(), isFalse);
      }, variant: _on(platform));

      testWidgets('a no in the system prompt: false, no dialog after it', (
        tester,
      ) async {
        final service = _FakeService(
          AppPermissionStatus.denied,
          afterRequest: platform == TargetPlatform.iOS
              ? AppPermissionStatus.permanentlyDenied
              : AppPermissionStatus.denied,
        );
        final result = await _tap(tester, service);
        expect(await result, isFalse);
        expect(_dialogShown(), isFalse);
      }, variant: _on(platform));

      testWidgets('refused for good: what stops working + Open Settings; '
          'the answer is read again on return', (tester) async {
        final service = _FakeService(
          AppPermissionStatus.permanentlyDenied,
          afterSettings: AppPermissionStatus.granted,
        );
        final result = await _tap(tester, service);
        expect(find.textContaining(_withoutIt), findsOneWidget);
        await tester.tap(find.text(_l10n.permissionOpenSettings));
        await tester.pumpAndSettle();
        expect(service.settingsOpened, 1);
        _lifecycle
          ..changed(AppLifecycleState.paused)
          ..changed(AppLifecycleState.resumed);
        expect(await result, isTrue);
        expect(service.requests, 0);
      }, variant: _on(platform));

      testWidgets('refused for good, Cancel: false, Settings not opened', (
        tester,
      ) async {
        final service = _FakeService(AppPermissionStatus.permanentlyDenied);
        final result = await _tap(tester, service);
        await tester.tap(find.text(_l10n.cancel));
        await tester.pumpAndSettle();
        expect(await result, isFalse);
        expect(service.settingsOpened, 0);
      }, variant: _on(platform));

      testWidgets('restricted: a message only, no Settings, no prompt', (
        tester,
      ) async {
        final service = _FakeService(AppPermissionStatus.restricted);
        final result = await _tap(tester, service);
        expect(find.text(_l10n.permissionRestrictedTitle), findsOneWidget);
        expect(find.text(_l10n.permissionOpenSettings), findsNothing);
        await tester.tap(find.text(_l10n.ok));
        await tester.pumpAndSettle();
        expect(await result, isFalse);
        expect(service.requests, 0);
        expect(service.settingsOpened, 0);
      }, variant: _on(platform));
    });
  }

  group('iOS:', () {

    testWidgets('with an explanation: one button, Continue, which always '
        'leads to the system prompt (no "Not now")', (tester) async {
      final service = _FakeService(AppPermissionStatus.denied);
      final result = await _tap(tester, service, explainFirst: true);
      expect(find.textContaining(_reason), findsOneWidget);
      expect(find.text(_l10n.permissionContinue), findsOneWidget);
      expect(find.text(_l10n.permissionNoThanks), findsNothing);
      expect(find.text(_l10n.cancel), findsNothing);
      // A tap outside doesn't skip it either.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.textContaining(_reason), findsOneWidget);
      expect(service.requests, 0);

      await tester.tap(find.text(_l10n.permissionContinue));
      await tester.pumpAndSettle();
      expect(service.requests, 1);
      expect(await result, isTrue);
    }, variant: _on(TargetPlatform.iOS));

    testWidgets('Android\'s rationale is never shown on iOS', (tester) async {
      final service = _FakeService(AppPermissionStatus.denied, rationale: true);
      await _tap(tester, service);
      expect(find.text(_l10n.permissionNoThanks), findsNothing);
      expect(service.requests, 1);
    }, variant: _on(TargetPlatform.iOS));
  });

  group('Android:', () {

    testWidgets('rationale only when Android asks for it: No thanks / '
        'Continue', (tester) async {
      final service = _FakeService(AppPermissionStatus.denied, rationale: true);
      final result = await _tap(tester, service);
      expect(find.textContaining(_reason), findsOneWidget);
      expect(find.text(_l10n.permissionNoThanks), findsOneWidget);
      await tester.tap(find.text(_l10n.permissionContinue));
      await tester.pumpAndSettle();
      expect(service.requests, 1);
      expect(await result, isTrue);
    }, variant: _on(TargetPlatform.android));

    testWidgets('No thanks: false, the system prompt is never shown', (
      tester,
    ) async {
      final service = _FakeService(AppPermissionStatus.denied, rationale: true);
      final result = await _tap(tester, service);
      await tester.tap(find.text(_l10n.permissionNoThanks));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
      expect(service.requests, 0);
    }, variant: _on(TargetPlatform.android));

    testWidgets('"don\'t ask again" reads as denied: once asked, the next tap '
        'offers Settings instead of looping on a silent prompt', (
      tester,
    ) async {
      // Android: denied, no rationale, and the request returns at once.
      final service = _FakeService(
        AppPermissionStatus.denied,
        afterRequest: AppPermissionStatus.denied,
      );
      expect(await (await _tap(tester, service)), isFalse);
      expect(service.requests, 1);

      final second = await _tap(tester, service, pump: false);
      expect(find.text(_l10n.permissionOpenSettings), findsOneWidget);
      expect(find.textContaining(_withoutIt), findsOneWidget);
      expect(service.requests, 1, reason: 'no silent second prompt');
      await tester.tap(find.text(_l10n.cancel));
      await tester.pumpAndSettle();
      expect(await second, isFalse);
    }, variant: _on(TargetPlatform.android));

    testWidgets('asked before and Android wants a rationale: the rationale, '
        'not Settings', (tester) async {
      final service = _FakeService(
        AppPermissionStatus.denied,
        afterRequest: AppPermissionStatus.denied,
      );
      await _tap(tester, service);
      service.rationale = true;
      await _tap(tester, service, pump: false);
      expect(find.text(_l10n.permissionNoThanks), findsOneWidget);
      expect(find.text(_l10n.permissionOpenSettings), findsNothing);
    }, variant: _on(TargetPlatform.android));
  });
}
