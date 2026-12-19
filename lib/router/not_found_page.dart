import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/router/page_transitions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The page for a location no route matches (a bad deep link, a bad
/// `INITIAL_ROUTE`): `GoRouter(errorPageBuilder: notFoundPage)`.
///
/// The app's own empty state ([EmptyState]), in the user's language, with
/// "Go home". The unmatched location goes to the route log, not the screen.
Page<void> notFoundPage(BuildContext context, GoRouterState state) =>
    appPage(context, state, const _NotFoundScreen());

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: EmptyState(
        icon: Icons.link_off,
        title: context.l10n.pageNotFoundTitle,
        message: context.l10n.pageNotFoundMessage,
        action: FilledButton(
          onPressed: () => context.go(RouteNames.home),
          child: Text(context.l10n.goHome),
        ),
      ),
    ),
  );
}
