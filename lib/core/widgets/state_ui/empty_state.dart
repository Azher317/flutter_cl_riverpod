import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/state_ui/state_message.dart';
import 'package:flutter/material.dart';

/// The empty state: nothing failed, so it never offers Retry. Its [action],
/// if any, is something the user can change (clear a search, add an item).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  /// A search that found nothing: "No results for ‹query›" and a Clear
  /// action ([onClear] usually clears the search field).
  static EmptyState noResults(
    BuildContext context, {
    required String query,
    required VoidCallback onClear,
  }) => EmptyState(
    icon: Icons.search_off,
    title: context.l10n.noResultsFor(query),
    action: TextButton(
      onPressed: onClear,
      child: Text(context.l10n.clearSearch),
    ),
  );

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return StateMessage(
      icon: icon,
      title: title,
      message: message,
      action: action,
    );
  }
}
