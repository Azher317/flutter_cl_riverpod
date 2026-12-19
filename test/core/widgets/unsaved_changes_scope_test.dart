// Rule: back never loses work (lib/core/widgets/unsaved_changes_scope.dart).
// A form with changes asks "Discard changes?" (Keep editing / Discard, the
// latter in the error colour) on system back, the app-bar back, the iOS
// edge swipe and a tap outside its sheet; a sheet with changes can't be
// dragged closed; a form without changes leaves at once; a multi-step form
// goes back a step first.
import 'dart:async';

import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/custom_app_bar.dart';
import 'package:app/core/widgets/overlay/custom_modal_bottom_sheet.dart';
import 'package:app/core/widgets/unsaved_changes_scope.dart';
import 'package:app/router/page_transitions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

final _en = lookupAppLocalizations(const Locale('en'));

/// A one-field form; [steps] > 1 makes it a wizard.
class _Form extends StatefulWidget {
  const _Form({this.steps = 1, this.onDiscard});

  final int steps;
  final VoidCallback? onDiscard;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final controller = TextEditingController();
  int step = 0;

  @override
  void initState() {
    super.initState();
    controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesScope(
    hasChanges: controller.text.isNotEmpty,
    onStepBack: step > 0 ? () => setState(() => step--) : null,
    onDiscard: widget.onDiscard,
    child: Scaffold(
      appBar: customAppBar(context, leading: LeadingButton.flatIcon),
      body: Column(
        children: [
          Text('step $step'),
          TextField(controller: controller),
          if (step < widget.steps - 1)
            TextButton(
              onPressed: () => setState(() => step++),
              child: const Text('next'),
            ),
        ],
      ),
    ),
  );
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  Widget form = const _Form(),
  TextDirection direction = TextDirection.ltr,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => appPage(
          context,
          state,
          Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  const Text('list'),
                  TextButton(
                    onPressed: () => customModalBottomSheet<void>(
                      context,
                      child: const _Form(),
                    ),
                    child: const Text('sheet'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/form',
        pageBuilder: (context, state) => appPage(context, state, form),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.light(),
      routerConfig: router,
      locale: const Locale('en'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) =>
          Directionality(textDirection: direction, child: child!),
    ),
  );
  unawaited(router.push('/form'));
  await tester.pumpAndSettle();
  return router;
}

Future<void> _type(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), 'half-written');
  await tester.pump();
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// A slow swipe from the leading edge across most of the screen.
Future<void> _edgeSwipe(WidgetTester tester, {bool rtl = false}) async {
  final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
  final swipe = await tester.startGesture(Offset(rtl ? width - 5 : 5, 300));
  for (var i = 0; i < 20; i++) {
    await swipe.moveBy(Offset(rtl ? -20 : 20, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await swipe.up();
  await tester.pumpAndSettle();
}

Finder get _question => find.text(_en.discardChangesTitle);

void main() {
  testWidgets('no changes: system back leaves at once', (tester) async {
    await _pump(tester);
    await _systemBack(tester);
    expect(_question, findsNothing);
    expect(find.text('list'), findsOneWidget);
  });

  testWidgets('changes: system back asks; Keep editing stays with the text, '
      'Discard leaves', (tester) async {
    var discarded = 0;
    await _pump(tester, form: _Form(onDiscard: () => discarded++));
    await _type(tester);

    await _systemBack(tester);
    expect(_question, findsOneWidget);
    expect(find.text(_en.keepEditing), findsOneWidget);
    await tester.tap(find.text(_en.keepEditing));
    await tester.pumpAndSettle();
    expect(find.text('half-written'), findsOneWidget);
    expect(discarded, 0);

    await _systemBack(tester);
    await tester.tap(find.text(_en.discard));
    await tester.pumpAndSettle();
    expect(find.text('list'), findsOneWidget);
    expect(discarded, 1);
  });

  testWidgets('Discard is drawn in the error colour', (tester) async {
    await _pump(tester);
    await _type(tester);
    await _systemBack(tester);
    final discard = tester.widget<TextButton>(
      find.widgetWithText(TextButton, _en.discard),
    );
    final context = tester.element(_question);
    expect(
      discard.style?.foregroundColor?.resolve({}),
      Theme.of(context).colorScheme.error,
    );
  });

  testWidgets('changes: the app-bar back asks', (tester) async {
    await _pump(tester);
    await _type(tester);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(_question, findsOneWidget);
    expect(find.text('half-written'), findsOneWidget);
  });

  testWidgets('iOS, changes: the edge swipe asks, and the form stays', (
    tester,
  ) async {
    await _pump(tester);
    await _type(tester);
    await _edgeSwipe(tester);
    expect(_question, findsOneWidget);
    expect(find.text('half-written'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS, right to left, changes: the swipe from the right edge '
      'asks', (tester) async {
    await _pump(tester, direction: TextDirection.rtl);
    await _type(tester);
    await _edgeSwipe(tester, rtl: true);
    expect(_question, findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS, no changes: the edge swipe goes back as usual', (
    tester,
  ) async {
    await _pump(tester);
    await _edgeSwipe(tester);
    expect(_question, findsNothing);
    expect(find.text('list'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a sheet with changes: a tap outside asks, and dragging it down '
      'does not close it', (tester) async {
    final router = await _pump(tester);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('sheet'));
    await tester.pumpAndSettle();
    await _type(tester);

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(_question, findsOneWidget);
    await tester.tap(find.text(_en.keepEditing));
    await tester.pumpAndSettle();

    await tester.drag(find.text('step 0'), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('half-written'), findsOneWidget);
    expect(_question, findsNothing);
  });

  testWidgets('a sheet without changes closes on a tap outside', (
    tester,
  ) async {
    final router = await _pump(tester);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('sheet'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(_question, findsNothing);
    expect(find.text('step 0'), findsNothing);
  });

  testWidgets('a wizard: back goes to the previous step first, then leaves', (
    tester,
  ) async {
    await _pump(tester, form: const _Form(steps: 3));
    await tester.tap(find.text('next'));
    await tester.pump();
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('step 2'), findsOneWidget);

    await _systemBack(tester);
    expect(find.text('step 1'), findsOneWidget);
    await _systemBack(tester);
    expect(find.text('step 0'), findsOneWidget);
    expect(_question, findsNothing);
    await _systemBack(tester);
    expect(find.text('list'), findsOneWidget);
  });
}
