import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// "No internet connection": a slim, calm bar under the status bar while the
/// server can't be reached. Placed once, around every route (lib/app.dart's
/// builder, fed by `isOfflineProvider`); never per screen.
///
/// - Shown at once when [offline] turns true (the 1.5 s settle is
///   `Reachability`'s), gone when it turns false. Its text fades in, except
///   under reduced motion.
/// - Announced to screen readers once each time it appears.
/// - The screens below it lose the status-bar padding the bar now covers, so
///   nothing is drawn twice and nothing hides under it.
/// - [offlineOf] tells the widgets below whether the app is offline:
///   `AppAsyncView` reloads a load that failed for the connection when it
///   comes back.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key, required this.offline, required this.child});

  final bool offline;
  final Widget child;

  /// Whether the app is offline, or `null` outside an [OfflineBanner] (a
  /// widget test). Rebuilds the caller when it changes.
  static bool? offlineOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OfflineScope>()?.offline;

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  @override
  void initState() {
    super.initState();
    if (widget.offline) _announce();
  }

  @override
  void didUpdateWidget(OfflineBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.offline && !oldWidget.offline) _announce();
  }

  void _announce() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.offline) return;
      SemanticsService.sendAnnouncement(
        View.of(context),
        context.l10n.offlineBanner,
        Directionality.of(context),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final offline = widget.offline;
    return _OfflineScope(
      offline: offline,
      child: Column(
        children: [
          if (offline) const _Bar(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: offline,
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final color = scheme.onSurfaceVariant;
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.cloud_off_outlined,
            size: IconSize.small,
            color: color,
          ),
        ),
        const SizedBox(width: Insets.small),
        Flexible(
          child: CustomText(
            context.l10n.offlineBanner,
            style: context.textTheme.labelMedium?.copyWith(color: color),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
    return Material(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: MediaQuery.paddingOf(context).top + Insets.extraSmall,
          bottom: Insets.extraSmall,
          start: Insets.medium,
          end: Insets.medium,
        ),
        child: context.reduceMotion
            ? row
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Time.small,
                builder: (context, t, child) =>
                    Opacity(opacity: t, child: child),
                child: row,
              ),
      ),
    );
  }
}

class _OfflineScope extends InheritedWidget {
  const _OfflineScope({required this.offline, required super.child});

  final bool offline;

  @override
  bool updateShouldNotify(_OfflineScope oldWidget) =>
      offline != oldWidget.offline;
}
