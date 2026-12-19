@Tags(['screenshot'])
library;


import 'package:app/core/pagination/paging_lib.dart';
import 'package:app/core/widgets/overlay/custom_dialog.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart'; // new_app:sign-in
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../helpers/render_screen.dart';
import '../helpers/state_screens.dart';

/// The shared states every list screen falls back to (error, empty), the
/// form dialog and the sign-in screen, to `build/screens/shared-<what>-<theme>.png`;
/// and AppAsyncView's states (error, empty, data with a failed refresh,
/// loading) in Arabic and English, to
/// `build/screens/shared-async-<state>-<lang>-<theme>.png`; and AppPagedList's
/// (first-load, error, next-page-error, empty, end) to
/// `build/screens/shared-paged-<state>-<lang>-<theme>.png`.
/// Run after changing one of them:
/// `flutter test --tags screenshot --run-skipped test/screens/shared_states_screenshot_test.dart`
void main() {
  setUpAll(loadScreenFonts);

  final controller = PagingController<int, int>(
    getNextPageKey: (state) => state.nextIntPageKey,
    fetchPage: (_) => const [],
  );
  tearDownAll(controller.dispose);

  final views = <String, Widget>{
    'error': Scaffold(
      body: DefaultErrorWidget(Exception(), StackTrace.empty, onRetry: () {}),
    ),
    'empty': Scaffold(
      body: Builder(
        builder: (context) => controller
            .defaultListDelegate(
              context: context,
              itemBuilder: (_, _, _) => const SizedBox(),
            )
            .noItemsFoundIndicatorBuilder!(context),
      ),
    ),
    'dialog': Scaffold(
      body: Center(
        child: CustomDialog(
          titleText: 'Title',
          isLoading: false,
          onAdd: () {},
          children: const [Text('Content')],
        ),
      ),
    ),
    'login': const LoginScreen(), // new_app:sign-in
  };

  for (final MapEntry(key: name, value: view) in views.entries) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('$name, ${mode.name}', (tester) async {
        final file = await renderScreen(
          tester,
          screen: 'shared-$name',
          state: mode.name,
          child: view,
          themeMode: mode,
          wait: const Duration(milliseconds: 500),
        );
        expect(file.existsSync(), isTrue);
      });
    }
  }

  for (final state in ['error', 'empty', 'refresh-failed', 'loading']) {
    for (final lang in ['ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('async $state, $lang, ${mode.name}', (tester) async {
          final file = await renderScreen(
            tester,
            screen: 'shared-async',
            state: '$state-$lang-${mode.name}',
            child: AsyncStateScreen(state),
            locale: Locale(lang),
            themeMode: mode,
            // Past the 300 ms delay, so the skeleton shows.
            wait: const Duration(milliseconds: 600),
          );
          expect(file.existsSync(), isTrue);
        });
      }
    }
  }

  for (final state in [
    'first-load',
    'error',
    'next-page-error',
    'empty',
    'end',
  ]) {
    for (final lang in ['ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('paged $state, $lang, ${mode.name}', (tester) async {
          final file = await renderScreen(
            tester,
            screen: 'shared-paged',
            state: '$state-$lang-${mode.name}',
            child: PagedStateScreen(state),
            locale: Locale(lang),
            themeMode: mode,
            wait: const Duration(milliseconds: 600),
          );
          expect(file.existsSync(), isTrue);
        });
      }
    }
  }
}

