import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/widgets/state_ui/loading_gate.dart';
import 'package:flutter/material.dart';

/// A `FilledButton` for an action that takes time.
///
/// While [isLoading] it ignores taps at once, but its spinner appears only
/// after [Time.loadingDelay] (300 ms) and, once shown, stays at least
/// [Time.loadingMinimum] (500 ms) ([LoadingGate]): a fast answer shows no
/// spinner, a slow one never flashes it. The button stays disabled while the
/// spinner is held.
class FilledLoadingButton extends StatefulWidget {
  const FilledLoadingButton({
    super.key,
    required this.isLoading,
    required this.child,
    required this.onPressed,
  });

  final bool isLoading;
  final Widget child;

  final VoidCallback onPressed;

  @override
  State<FilledLoadingButton> createState() => _FilledLoadingButtonState();
}

class _FilledLoadingButtonState extends State<FilledLoadingButton> {
  final _gate = LoadingGate();

  @override
  void initState() {
    super.initState();
    _gate
      ..busy = widget.isLoading
      ..addListener(_redraw);
  }

  @override
  void didUpdateWidget(FilledLoadingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _gate.busy = widget.isLoading;
  }

  void _redraw() => setState(() {});

  static void _ignore() {}

  @override
  void dispose() {
    _gate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spinning = _gate.visible;
    // Busy but no spinner yet: keep the enabled look (no grey flash for a
    // fast action) and swallow taps, ripple included.
    final waiting = widget.isLoading && !spinning;
    return AbsorbPointer(
      absorbing: waiting,
      child: _button(context, spinning, waiting),
    );
  }

  Widget _button(BuildContext context, bool spinning, bool waiting) {
    return FilledButton(
      onPressed: spinning ? null : (waiting ? _ignore : widget.onPressed),
      child: spinning
          ? SizedBox(
              height: IconSize.medium,
              width: IconSize.medium,
              // The platform's own spinner (iOS activity indicator on
              // Apple platforms), in the button's label colour.
              child: CircularProgressIndicator.adaptive(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(
                  Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            )
          : widget.child,
    );
  }
}
