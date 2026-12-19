import 'package:app/core/errors/failures.dart';
import 'package:app/core/messaging/failure_messenger.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/usecase/cached.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/state_ui/app_skeleton.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/core/widgets/state_ui/last_updated_label.dart';
import 'package:app/core/widgets/state_ui/loading_gate.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:app/core/widgets/text.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one way a screen shows data it loads: every state, the same way.
///
/// ```dart
/// AppAsyncView(
///   value: ref.watch(itemsProvider),
///   skeleton: (context) => ItemsList(items: ItemEntity.placeholders(6)),
///   data: (context, items) => ItemsList(items: items),
///   isEmpty: (items) => items.isEmpty,
///   empty: (context) => EmptyState(title: context.l10n.noItemsFoundError),
///   onRetry: () => ref.invalidate(itemsProvider),
///   onRefresh: () => ref.refresh(itemsProvider.future),
/// )
/// ```
///
/// | State | Shown |
/// |---|---|
/// | loading, no data (also while Riverpod retries) | nothing for 300 ms, then [skeleton] in [AppSkeleton], held ≥ 500 ms; at 5 s a "still loading" line |
/// | data | [data] |
/// | data, [isEmpty] | [empty] (only when settled: never while loading or on error) |
/// | pull-to-refresh | the data; only the refresh indicator moves |
/// | reloading | the data, a thin bar on top after 300 ms (still with reduced motion) |
/// | refresh failed | the data, the failure once as a snackbar, "updated X ago" |
/// | error, no data | [DefaultErrorWidget]: the failure's own message + Retry |
/// | data from the device's cache ([Cached] with `savedAt`: the server could not be reached) | the data, "updated X ago" from the save time; no error |
/// | the connection comes back ([OfflineBanner]) | a load that failed for the connection, or cached data, loads again by itself ([onRetry]) |
/// | silent failure (cancelled) | what was there |
/// | an error that is not a [Failure] | the generic message (+ Retry), logged |
///
/// The error and empty states and the "still loading" line are announced to
/// screen readers once. Timing: [LoadingGate]. The [data] builder should be
/// scrollable when [onRefresh] is set (a list); the empty and error states
/// are made pullable here.
class AppAsyncView<T> extends StatefulWidget {
  const AppAsyncView({
    super.key,
    required this.value,
    required this.skeleton,
    required this.data,
    required this.onRetry,
    this.isEmpty,
    this.empty,
    this.onRefresh,
  }) : assert(
         (isEmpty == null) == (empty == null),
         'isEmpty and empty go together',
       );

  /// The provider's state, from `ref.watch`.
  final AsyncValue<T> value;

  /// The real widgets fed placeholder data; drawn as bones (presentation.md,
  /// "Loading states").
  final WidgetBuilder skeleton;

  final Widget Function(BuildContext context, T data) data;

  /// Retry after a load with no data failed; usually `ref.invalidate`.
  final VoidCallback onRetry;

  /// Whether loaded data counts as empty; then [empty] is shown.
  final bool Function(T data)? isEmpty;

  /// The screen's own empty state. Its title is what screen readers hear.
  final EmptyState Function(BuildContext context)? empty;

  /// Set to wrap the content in pull-to-refresh; usually
  /// `() => ref.refresh(provider.future)`.
  final Future<void> Function()? onRefresh;

  @override
  State<AppAsyncView<T>> createState() => _AppAsyncViewState<T>();
}

class _AppAsyncViewState<T> extends State<AppAsyncView<T>> {
  final _skeletonGate = LoadingGate();
  final _barGate = LoadingGate();

  /// The last state worth showing (a silent failure never replaces it).
  late AsyncValue<T> _shown;
  DateTime? _loadedAt;

  /// The last error already reported (snackbar or log), so a rebuild never
  /// repeats it.
  Object? _reported;

  /// The state last announced to screen readers ('error', 'empty', 'slow').
  String? _announced;

  /// Whether the app was offline at the last look ([OfflineBanner.offlineOf]).
  bool? _offline;
  bool _pulling = false;

  /// Keeps the data's widgets (and their scroll position) when the bar or
  /// the label wraps them.
  final _contentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _shown = _accept(widget.value, const AsyncLoading());
    _sync();
    _skeletonGate.addListener(_redraw);
    _barGate.addListener(_redraw);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final offline = OfflineBanner.offlineOf(context);
    final backOnline = _offline == true && offline == false;
    _offline = offline;
    if (backOnline && _failedForConnection) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onRetry();
      });
    }
  }

  /// Whether what is shown would change once the server is reachable again:
  /// a load that failed for the connection, or a copy from the cache.
  bool get _failedForConnection {
    final v = _shown;
    if (v.isLoading) return false;
    final error = v.error;
    if (error is NetworkFailure || error is TimeoutFailure) return true;
    return _savedAt(v) != null;
  }

  /// The save time of data that came from the device's cache, else `null`.
  static DateTime? _savedAt(AsyncValue<Object?> v) {
    final data = v.hasValue ? v.value : null;
    return data is Cached ? data.savedAt : null;
  }

  @override
  void didUpdateWidget(AppAsyncView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _shown = _accept(widget.value, _shown);
      _sync();
    }
  }

  @override
  void dispose() {
    _skeletonGate.dispose();
    _barGate.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  /// A silent failure (cancelled) keeps what was there.
  AsyncValue<T> _accept(AsyncValue<T> next, AsyncValue<T> was) {
    final error = next.error;
    if (next.isLoading || error is! Failure || !error.isSilent) return next;
    return next.hasValue ? AsyncData<T>(next.value as T) : was;
  }

  /// Updates the gates, the last-loaded time and the one-time reports.
  void _sync() {
    final v = _shown;
    _skeletonGate.busy = !v.hasValue && (v.isLoading || v.retrying);
    _barGate.busy = v.hasValue && v.isLoading && !_pulling;
    if (v.hasValue && !v.hasError) {
      if (!v.isLoading) {
        _loadedAt = clock.now();
      } else {
        _loadedAt ??= clock.now();
      }
    }
    final error = v.error;
    if (error == null || v.isLoading || identical(error, _reported)) return;
    _reported = error;
    final stack = v.stackTrace;
    final refreshFailed = v.hasValue;
    if (error is! Failure) AppLogger.handle(error, stack, 'AppAsyncView');
    if (!refreshFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (error is Failure) {
        context.showFailure(error);
      } else {
        AppMessenger.show(
          context.l10n.defaultErrorMessage,
          type: MessageType.error,
        );
      }
    });
  }

  Future<void> _pull() async {
    setState(() => _pulling = true);
    _barGate.busy = false;
    try {
      await widget.onRefresh!();
    } on Object catch (_) {
      // The provider's own AsyncError shows it (snackbar + kept data).
    } finally {
      if (mounted) {
        setState(() => _pulling = false);
        _sync();
      }
    }
  }

  /// Announces [message] once while the view stays in state [key].
  void _announceOnce(String? key, [String message = '']) {
    if (key == _announced) return;
    _announced = key;
    if (key == null || message.isEmpty) return;
    final view = View.of(context);
    final direction = Directionality.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SemanticsService.sendAnnouncement(view, message, direction);
    });
  }

  @override
  Widget build(BuildContext context) {
    final v = _shown;
    // A skeleton on screen stays its minimum time, even if the answer came.
    if (_skeletonGate.visible) return _loading(context);
    if (!v.hasValue) {
      if (v.isLoading || v.retrying || !v.hasError) return _loading(context);
      final error = v.error!;
      _announceOnce('error', DefaultErrorWidget.messageFor(context, error));
      return _pullable(
        DefaultErrorWidget(
          error,
          v.stackTrace ?? StackTrace.empty,
          onRetry: widget.onRetry,
        ),
      );
    }

    final data = v.value as T;
    final settled = !v.isLoading && !v.hasError;
    Widget content;
    if (settled && (widget.isEmpty?.call(data) ?? false)) {
      final empty = widget.empty!(context);
      _announceOnce('empty', empty.title);
      content = _pullable(empty);
    } else {
      _announceOnce(null);
      content = widget.data(context, data);
      if (widget.onRefresh != null) {
        content = RefreshIndicator(onRefresh: _pull, child: content);
      }
      content = KeyedSubtree(key: _contentKey, child: content);
    }

    final labelTime = _savedAt(v) ?? (v.hasError ? _loadedAt : null);
    if (labelTime != null) {
      content = _belowLabel(LastUpdatedLabel(labelTime), content);
    }
    if (!_barGate.visible) return content;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        content,
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          // The data stays readable; the bar is only a hint.
          child: ExcludeSemantics(
            child: LinearProgressIndicator(
              // Reduced motion: a still bar, no sweep.
              value: context.reduceMotion ? 1 : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _loading(BuildContext context) {
    if (!_skeletonGate.visible) {
      _announceOnce(null);
      return const SizedBox.shrink();
    }
    final skeleton = AppSkeleton(
      enabled: true,
      child: widget.skeleton(context),
    );
    if (!_skeletonGate.slow) {
      _announceOnce(null);
      return skeleton;
    }
    final text = context.l10n.stillLoading;
    _announceOnce('slow', text);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        skeleton,
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: Insets.largeAll,
            child: CustomText(
              text,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  /// The empty and error states, pullable when [AppAsyncView.onRefresh] is
  /// set.
  Widget _pullable(Widget child) {
    if (widget.onRefresh == null) return child;
    return RefreshIndicator(
      onRefresh: _pull,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _belowLabel(Widget label, Widget content) {
    final header = Padding(padding: Insets.smallAll, child: label);
    return LayoutBuilder(
      builder: (context, constraints) => constraints.hasBoundedHeight
          ? Column(
              children: [
                header,
                Expanded(child: content),
              ],
            )
          : Column(mainAxisSize: MainAxisSize.min, children: [header, content]),
    );
  }
}
