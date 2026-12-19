import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/pagination/paging_list_delegate.dart';
import 'package:app/core/widgets/overlay/custom_dialog.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../helpers/pump_app.dart';

/// A button's label takes the button's own foreground colour (white on a
/// filled button), never the body text colour. These failed while the shared
/// widgets labelled their buttons with CustomText, which sets the body colour
/// itself.
void main() {
  final l10n = lookupAppLocalizations(appDefaultLocale);

  Color? labelColour(WidgetTester tester, String label) =>
      tester.renderObject<RenderParagraph>(find.text(label)).text.style?.color;

  ColorScheme scheme(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold))).colorScheme;

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group('${mode.name}:', () {
      testWidgets('DefaultErrorWidget retry button', (tester) async {
        await pumpApp(
          tester,
          DefaultErrorWidget(Exception(), StackTrace.empty, onRetry: () {}),
          themeMode: mode,
        );
        expect(labelColour(tester, l10n.retry), scheme(tester).onPrimary);
      });

      testWidgets('DefaultErrorWidget takes its own text and button text', (
        tester,
      ) async {
        await pumpApp(
          tester,
          DefaultErrorWidget(
            Exception(),
            StackTrace.empty,
            onRetry: () {},
            title: 'Tasks did not load',
            retryLabel: 'Load again',
          ),
          themeMode: mode,
        );
        expect(find.text('Tasks did not load'), findsOneWidget);
        expect(labelColour(tester, 'Load again'), scheme(tester).onPrimary);
      });

      // The empty state has no button: nothing failed, so no Retry
      // (app_paged_list_test.dart).
      testWidgets('paged list error state button', (tester) async {
        final controller = PagingController<int, int>(
          getNextPageKey: (state) => state.nextIntPageKey,
          fetchPage: (_) => const [],
        );
        addTearDown(controller.dispose);
        await pumpApp(
          tester,
          Builder(
            builder: (context) => controller
                .defaultListDelegate(
                  context: context,
                  itemBuilder: (_, _, _) => const SizedBox(),
                )
                .firstPageErrorIndicatorBuilder!(context, Exception()),
          ),
          themeMode: mode,
        );
        expect(labelColour(tester, l10n.retry), scheme(tester).onPrimary);
      });

      testWidgets('paged list takes a screen\'s own states', (tester) async {
        final controller = PagingController<int, int>(
          getNextPageKey: (state) => state.nextIntPageKey,
          fetchPage: (_) => const [],
        );
        addTearDown(controller.dispose);
        await pumpApp(
          tester,
          Builder(
            builder: (context) {
              final delegate = controller.defaultListDelegate(
                context: context,
                itemBuilder: (_, _, _) => const SizedBox(),
                skeletonRow: (_) => const Text('L'),
                skeletonCount: 1,
                errorTitle: 'E',
                empty: (_) => const EmptyState(title: 'N'),
              );
              return Column(
                children: [
                  delegate.firstPageProgressIndicatorBuilder!(context),
                  delegate.firstPageErrorIndicatorBuilder!(
                    context,
                    Exception(),
                  ),
                  delegate.noItemsFoundIndicatorBuilder!(context),
                ],
              );
            },
          ),
          themeMode: mode,
        );
        for (final text in ['L', 'E', 'N']) {
          expect(find.text(text), findsOneWidget);
        }
      });

      testWidgets('CustomDialog add and cancel buttons', (tester) async {
        await pumpApp(
          tester,
          ProviderScope(
            child: CustomDialog(
              titleText: 'Title',
              isLoading: false,
              onAdd: () {},
              children: const [],
            ),
          ),
          themeMode: mode,
        );
        expect(labelColour(tester, l10n.add), scheme(tester).onPrimary);
        // Cancel is a plain text button, never red (UX step 9).
        expect(labelColour(tester, l10n.cancel), scheme(tester).primary);
      });
    });
  }
}
