import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The page for a location no route matches (a bad deep link, a bad
/// `INITIAL_ROUTE`): `GoRouter(errorPageBuilder: notFoundPage)`.
///
/// go_router up to 16 drew this page itself. From 18 it builds its defaults
/// with `package:material_ui`, whose `MaterialApp` is not the one this app
/// uses, so it falls back to a plain, unthemed page. This keeps the page the
/// app always showed: go_router 16's Material page, unchanged, on the app's
/// theme. Its English text is go_router's own, as before.
Page<void> notFoundPage(BuildContext context, GoRouterState state) =>
    MaterialPage<void>(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: <String, String>{
        ...state.pathParameters,
        ...state.uri.queryParameters,
      },
      restorationId: state.pageKey.value,
      child: _NotFoundScreen(state.error),
    );

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen(this.error);

  final Exception? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Page Not Found')),
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SelectableText(error?.toString() ?? 'page not found'),
          TextButton(
            onPressed: () => context.go('/'),
            child: const Text('Home'),
          ),
        ],
      ),
    ),
  );
}
