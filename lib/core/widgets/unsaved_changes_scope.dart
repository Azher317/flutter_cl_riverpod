import 'dart:async';

import 'package:app/core/widgets/overlay/app_dialog.dart';
import 'package:flutter/material.dart';

/// Back never loses work. Wrap a form (its screen's `Scaffold`, or the
/// content of a sheet) and say whether it [hasChanges]:
///
/// - **No changes:** back works at once.
/// - **Changes:** system back (Android, also predictive back), the app-bar
///   back (`customAppBar`, `BackButton`), the iOS edge swipe and closing a
///   sheet by tapping outside it all ask first with the shared "Discard
///   changes?" dialog ([showDiscardChangesDialog]): Keep editing stays,
///   Discard ([onDiscard], then the page closes). The app's sheet
///   (`customModalBottomSheet`) can't be dragged closed meanwhile.
/// - **A multi-step form** past its first step passes [onStepBack]: back
///   goes to the previous step, without a question.
///
/// Built on [PopScope]. While it blocks back, Flutter turns the iOS edge
/// swipe off (the route is not "poppable"), so this adds its own swipe
/// area on the leading edge that asks the same question.
///
/// ```dart
/// UnsavedChangesScope(
///   hasChanges: changed,
///   onStepBack: step > 0 ? () => setStep(step - 1) : null,
///   onDiscard: draft.clear,
///   child: Scaffold(...),
/// )
/// ```
class UnsavedChangesScope extends StatefulWidget {
  const UnsavedChangesScope({
    super.key,
    required this.hasChanges,
    this.onStepBack,
    this.onDiscard,
    required this.child,
  });

  /// The form differs from what it opened with.
  final bool hasChanges;

  /// Set while a multi-step form is past its first step: back calls it.
  final VoidCallback? onStepBack;

  /// Runs when the user chose Discard, before the page closes (clear a
  /// saved draft, say).
  final VoidCallback? onDiscard;

  final Widget child;

  @override
  State<UnsavedChangesScope> createState() => _UnsavedChangesScopeState();
}

class _UnsavedChangesScopeState extends State<UnsavedChangesScope> {
  /// The width of iOS's own edge-swipe area.
  static const double _edgeWidth = 20;

  bool _asking = false;

  bool get _blocks => widget.hasChanges || widget.onStepBack != null;

  Future<void> _back(Object? result) async {
    if (widget.onStepBack case final stepBack?) {
      stepBack();
      return;
    }
    if (!widget.hasChanges || _asking) return;
    _asking = true;
    final discard = await showDiscardChangesDialog(context);
    _asking = false;
    if (!discard || !mounted) return;
    widget.onDiscard?.call();
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final edgeSwipe =
        _blocks &&
        Theme.of(context).platform == TargetPlatform.iOS &&
        route is PageRoute &&
        !route.isFirst;
    return PopScope<Object?>(
      canPop: !_blocks,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_back(result));
      },
      // The same tree whether or not the swipe area is on, so the form
      // never loses its state when it gains or loses changes.
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: _edgeWidth,
            child: edgeSwipe
                ? _EdgeSwipe(onSwipe: () => unawaited(_back(null)))
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// A swipe from the leading edge towards the trailing one, like iOS's
/// back swipe: far enough (a quarter of the screen) or fast enough.
class _EdgeSwipe extends StatefulWidget {
  const _EdgeSwipe({required this.onSwipe});

  final VoidCallback onSwipe;

  @override
  State<_EdgeSwipe> createState() => _EdgeSwipeState();
}

class _EdgeSwipeState extends State<_EdgeSwipe> {
  static const double _flingVelocity = 300;

  double _distance = 0;

  /// +1 when "back" is a swipe to the right (left-to-right text), -1 in RTL.
  double get _sign => Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragStart: (_) => _distance = 0,
    onHorizontalDragUpdate: (details) => _distance += details.delta.dx * _sign,
    onHorizontalDragEnd: (details) {
      final velocity = (details.primaryVelocity ?? 0) * _sign;
      final width = MediaQuery.sizeOf(context).width;
      if (_distance > width / 4 || velocity > _flingVelocity) {
        widget.onSwipe();
      }
    },
  );
}
