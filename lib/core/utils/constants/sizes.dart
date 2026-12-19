import 'dart:math' as math;

import 'package:flutter/material.dart';

class IconSize {
  const IconSize._();

  static const double extraSmall = 8.0;
  static const double small = 16.0;
  static const double medium = 24.0;
  static const double large = 32.0;
  static const double extraLarge = 48.0;
}

/// Corner radii: Material 3's shape scale, and only these values
/// (m3.material.io "Shape": 0, 4, 8, 12, 16, 20, 28, 32, 48, full). A radius
/// not on the scale is a design question, not a new token.
class BorderSize {
  const BorderSize._();

  /// 0: Square corners.
  static const double none = 0;
  /// 4: Checkboxes, small chips, text field tops.
  static const double extraSmall = 4;
  /// 8: Chips, small images.
  static const double small = 8;
  /// 12: Cards (M3 default), small containers.
  static const double medium = 12;
  /// 16: The brand's containers, overlays and buttons (`_AppShapes`).
  static const double large = 16;
  static const double largeIncreased = 20;
  /// 28: Dialogs and sheets in M3; large images.
  static const double extraLarge = 28;
  static const double extraLargeIncreased = 32;
  static const double extraExtraLarge = 48;

  /// Fully round: a pill or a circle (larger than any half-height it is
  /// used on; Flutter clamps it).
  static const double full = 100.0;

  static const BorderRadius noneRadius = BorderRadius.all(
    Radius.circular(none),
  );
  static const BorderRadius extraSmallRadius = BorderRadius.all(
    Radius.circular(extraSmall),
  );
  static const BorderRadius smallRadius = BorderRadius.all(
    Radius.circular(small),
  );
  static const BorderRadius mediumRadius = BorderRadius.all(
    Radius.circular(medium),
  );
  static const BorderRadius largeRadius = BorderRadius.all(
    Radius.circular(large),
  );
  static const BorderRadius largeIncreasedRadius = BorderRadius.all(
    Radius.circular(largeIncreased),
  );
  static const BorderRadius extraLargeRadius = BorderRadius.all(
    Radius.circular(extraLarge),
  );
  static const BorderRadius extraLargeIncreasedRadius = BorderRadius.all(
    Radius.circular(extraLargeIncreased),
  );
  static const BorderRadius extraExtraLargeRadius = BorderRadius.all(
    Radius.circular(extraExtraLarge),
  );
  static const BorderRadius fullRadius = BorderRadius.all(
    Radius.circular(full),
  );
}

class Insets {
  const Insets._();

  static const double none = 0.0;
  static const double extraSmall = 4.0;
  static const double small = 8.0;
  static const double medium = 16.0;
  static const double large = 24.0;
  static const double extraLarge = 32.0;

  /// Side margin from the screen edge to content on a phone.
  static const double screen = medium;

  /// Side margin on a tablet (opt-in tablet layer, `lib/core/layout/`).
  static const double screenTablet = large;

  static const EdgeInsets noneAll = EdgeInsets.all(none);
  static const EdgeInsets extraSmallAll = EdgeInsets.all(extraSmall);
  static const EdgeInsets smallAll = EdgeInsets.all(small);
  static const EdgeInsets mediumAll = EdgeInsets.all(medium);
  static const EdgeInsets largeAll = EdgeInsets.all(large);
  static const EdgeInsets extraLargeAll = EdgeInsets.all(extraLarge);
}

class BorderWidth {
  const BorderWidth._();

  static const double none = 0.0;
  static const double extraSmall = 1.0;
  static const double small = 2.0;
  static const double medium = 4.0;
  static const double large = 8.0;
  static const double extraLarge = 16.0;
}

class Time {
  const Time._();

  static const Duration none = Duration.zero;
  static const Duration extraSmall = Duration(milliseconds: 100);
  static const Duration small = Duration(milliseconds: 300);
  static const Duration medium = Duration(milliseconds: 500);
  static const Duration large = Duration(milliseconds: 700);
  static const Duration extraLarge = Duration(seconds: 1);

  /// The theme / language circular reveal ([ThemeRevealHost]).
  static const Duration reveal = Duration(milliseconds: 700);

  /// Sheets slide up over this…
  static const Duration sheetEnter = Duration(milliseconds: 350);

  /// …and down over this.
  static const Duration sheetExit = Duration(milliseconds: 250);

  /// How long typing must pause before a search is sent
  /// (`useDebouncedSearch`).
  static const Duration searchDebounce = Duration(milliseconds: 300);

  /// A network image fading in once loaded ([CachedImage]).
  static const Duration imageFade = Duration(milliseconds: 200);

  /// Content entering ([StaggeredEnter]).
  static const Duration enter = Duration(milliseconds: 300);

  /// The delay between two staggered items.
  static const Duration stagger = Duration(milliseconds: 50);

  /// One loop of the skeleton shimmer.
  static const Duration shimmer = Duration(milliseconds: 1200);

  /// The in-app splash stays at least this long, so it never flickers.
  static const Duration splashMinimum = Duration(milliseconds: 600);

  /// The splash's exit over the first screen.
  static const Duration splashExit = Duration(milliseconds: 400);

  /// A loading look (skeleton, reload bar, button spinner) appears only after
  /// this, so a fast answer shows nothing ([LoadingGate])…
  static const Duration loadingDelay = Duration(milliseconds: 300);

  /// …and once shown stays at least this long, so it never flashes.
  static const Duration loadingMinimum = Duration(milliseconds: 500);

  /// A load still running after this gets a "still loading" line.
  static const Duration loadingSlow = Duration(seconds: 5);

  /// How often "updated N minutes ago" ([LastUpdatedLabel]) redraws.
  static const Duration ageTick = Duration(minutes: 1);

  /// A full-screen dialog page's fade in and out (`AppPage`); normal
  /// pages use the platform's own timing.
  static const Duration page = Duration(milliseconds: 300);

  /// The longest a tap that opens a screen blocks the next tap while its
  /// page is on its way (`PushGuard`); released sooner once it lands.
  static const Duration pushGuard = Duration(milliseconds: 500);

  /// A long form saves its draft this long after the last keystroke
  /// (`FormDraft`).
  static const Duration draftSave = Duration(milliseconds: 500);

  /// A field's error shake ([FieldShake]).
  static const Duration shake = Duration(milliseconds: 350);

  /// The OTP caret blink period.
  static const Duration blink = Duration(seconds: 1);

  /// One step of a countdown (resend code).
  static const Duration tick = Duration(seconds: 1);

  /// The shortest gap between two haptics of the same kind ([AppHaptics]),
  /// so fast repeated taps don't stack.
  static const Duration hapticGap = Duration(milliseconds: 100);

  /// A snackbar without an action hides after this ([AppMessenger])…
  static const Duration message = Duration(seconds: 4);

  /// …plus one second for every [messageCharsPerSecond] characters past
  /// [messageShortChars], up to this. A snackbar with an action never hides
  /// by itself.
  static const Duration messageMax = Duration(seconds: 10);
  static const int messageShortChars = 60;
  static const int messageCharsPerSecond = 20;
}

/// Curves and motion constants. Pair a curve with a [Time]; never write a
/// `Cubic` inline in a widget.
class Motion {
  const Motion._();

  static const Curve standard = Easing.standard;

  /// Entering: sheets, dialogs, snackbars.
  static const Curve emphasizedDecelerate = Easing.emphasizedDecelerate;

  /// Leaving.
  static const Curve emphasizedAccelerate = Easing.emphasizedAccelerate;
  static const Curve linear = Curves.linear;

  /// A hard on/off step (the OTP caret blink).
  static const Curve step = Threshold(0.5);

  /// How far the screen behind an open bottom sheet leans back (3°, in
  /// radians): its bottom edge recedes, the top edge stays.
  static const double sheetLeanTilt = 3 * math.pi / 180;

  /// The perspective depth of that lean (the `Matrix4` w-per-z entry).
  static const double sheetLeanPerspective = 0.001;
}

/// Fixed layout measures.
class Layout {
  const Layout._();

  /// A window at least this wide is laid out as a tablet: sheets don't
  /// lean the screen behind them there.
  static const double tabletBreakpoint = 600;

  /// From this width, [TwoPane] shows its two panes side by side: Material
  /// 3's "expanded" window class (840 dp). Between 600 and 840 one pane
  /// with the rail; a portrait iPad (744–834) stays one pane.
  static const double twoPaneMinWidth = 840;

  /// Content never grows wider than this; the extra goes to the margins.
  static const double contentMaxWidth = 1040;

  /// A single column of reading or a form is capped at this.
  static const double singleColumnMaxWidth = 640;

  /// The splash logo, in the native splash and the in-app splash alike.
  static const double splashLogoSize = 120;
}
