#!/usr/bin/env bash
# Enforces CLAUDE.md layer rules 1, 2, 3, 5, 16, the Insets tokens and screen margins, button labels, the haptics, sheet
# and entrance rules (.claude/rules/motion-feedback.md), shared widgets over hand-built ones
# (.claude/rules/presentation.md), no digits-only input filter (Arabic-Indic
# digits must count), money only through context.iqd, logging through AppLogger
# (.claude/rules/observability.md), and in lib/features and lib/shared: theme
# colours and text styles only, go_router instead of Navigator.push, every
# route's page through appPage and UnsavedChangesScope over a raw PopScope
# (routing.md), and no
# Arabic text typed into UI code (.claude/rules/theming.md, routing.md,
# l10n.md), Kurdish strings that are really English, and the test rules (no skip:,
# no goldens, l10n over Arabic in find.text, overflow-only testAtScreenSizes;
# .claude/rules/testing.md), and the offline rules (only core/network reports
# reachability; only repositories touch the read cache; one AppLifecycleListener, in core/lifecycle). Comment lines never count. Runs on every commit (pre-commit hook)
# and in CI.
set -uo pipefail

fail=0
# Drops grep -n hits whose line is a comment (// or ///).
no_comments() { grep -vE '^[^:]+:[0-9]+:\s*///?' || true; }

# The hand-written .dart files of lib/features and lib/shared.
src_files() {
  find lib/features lib/shared -name '*.dart' ! -name '*.g.dart' ! -name '*.freezed.dart' 2>/dev/null | sort
}

# Prints "path:line: text" for every non-comment line matching the Perl regex
# $1 (read as UTF-8, so \x{0600} works) in the files on stdin.
perl_scan() {
  xargs -r env RX="$1" perl -CSD -ne '
    BEGIN { $rx = qr/$ENV{RX}/ }
    next if m{^\s*//};
    print "$ARGV:$.: $_" if $_ =~ $rx;
    close ARGV if eof' || true
}

report() {
  if [[ -n "$2" ]]; then
    echo "FAIL: $1"
    echo "$2" | sed 's/^/    /'
    fail=1
  fi
}

report "core/ imports a feature" \
  "$(grep -rn 'package:app/features' lib/core --include='*.dart' || true)"

report "core/ imports router/" \
  "$(grep -rn 'package:app/router' lib/core --include='*.dart' || true)"

# A feature file may import its OWN feature; only A→B (A!=B) is a violation.
# router/ is the sole non-feature importer allowed; core/ has its own check above.
report "cross-feature import (or non-router importer of a feature)" \
  "$(grep -rn 'package:app/features/' lib --include='*.dart' | awk -F: '
      { path=$1
        if (path ~ /^lib\/router\//) next
        if (path ~ /^lib\/core\//)   next
        if (path ~ /^lib\/features\//) {
          split(path, p, "/"); imp=p[3]
          match($0, /package:app\/features\/[A-Za-z0-9_]+/)
          split(substr($0, RSTART, RLENGTH), q, "/"); tgt=q[3]
          if (imp != tgt) print
          next
        }
        print
      }' || true)"

report "core/ imports shared/ (CLAUDE.md rule 16)" \
  "$(grep -rn 'package:app/shared' lib/core --include='*.dart' || true)"

report "shared/ imports a feature or router/ (CLAUDE.md rule 16)" \
  "$( [ -d lib/shared ] && grep -rnE 'package:app/(features|router)' lib/shared --include='*.dart' || true)"

report "raw numbers in EdgeInsets (use Insets tokens)" \
  "$(grep -rnE 'EdgeInsets[A-Za-z.]*\(([^)]*[^A-Za-z0-9_.])?[0-9]' lib/features $( [ -d lib/shared ] && echo lib/shared ) --include='*.dart' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# The same for a call spread over several lines: read each whole file.
report "raw numbers in a multi-line EdgeInsets (use Insets tokens)" \
  "$(src_files | xargs -r perl -0ne '
      while (/EdgeInsets[A-Za-z.]*\(([^()]*)\)/g) {
        my ($whole, $args, $at) = ($&, $1, $-[0]);
        next unless $args =~ /\n/;
        (my $code = $args) =~ s{//[^\n]*}{}g;
        next unless $code =~ /(?:^|[^A-Za-z0-9_.])[0-9]/;
        my $line = 1 + (() = substr($_, 0, $at) =~ /\n/g);
        (my $one = $whole) =~ s/\s+/ /g;
        print "$ARGV:$line: $one\n";
      }' || true)"

report "dio used outside core/network/" \
  "$(grep -rn 'package:dio/dio.dart' lib --include='*.dart' \
      | grep -vE '^[^:]*(core/network/|network_error_mapper)' | no_comments)"

report "HapticFeedback used outside AppHaptics (see docs/guides/haptics.md)" \
  "$(grep -rn 'HapticFeedback\.' lib --include='*.dart' \
      | grep -v 'lib/core/feedback/app_haptics.dart' | no_comments)"

report "showModalBottomSheet used directly (use customModalBottomSheet)" \
  "$(grep -rn 'showModalBottomSheet' lib --include='*.dart' | no_comments)"

# Screens and shared business code use the shared widgets instead of building
# their own. Each message names the widget to use.
feature_dirs="lib/features $( [ -d lib/shared ] && echo lib/shared )"

report "raw TextFormField/TextField in a feature (use CustomTextFormField or PhoneFormField, lib/core/widgets/form_fields)" \
  "$(grep -rnE '\b(TextFormField|TextField)\(' $feature_dirs --include='*.dart' | no_comments)"

report "showDatePicker in a feature (use CustomDatePickerFormField, lib/core/widgets/form_fields)" \
  "$(grep -rn 'showDatePicker(' $feature_dirs --include='*.dart' | no_comments)"

report "showTimePicker in a feature (use CustomTimePickerFormField, lib/core/widgets/form_fields)" \
  "$(grep -rn 'showTimePicker(' $feature_dirs --include='*.dart' | no_comments)"

# Platform controls (UX step 9): the iOS switch, wheel pickers, alerts and
# spinners come from the shared widgets, which pick the platform's own.
report "date/time picker opened outside adaptive_pickers.dart (use CustomDatePickerFormField / CustomTimePickerFormField; they show the iOS wheel on Apple platforms)" \
  "$(grep -rnE '\b(showDatePicker|showTimePicker)\(|CupertinoDatePicker\(' lib --include='*.dart' \
      | grep -v 'lib/core/widgets/form_fields/adaptive_pickers.dart' | no_comments)"

report "raw switch in a feature (use AppSwitch, lib/core/widgets/app_switch.dart: the platform's own switch)" \
  "$(grep -rnE '\b(Switch|SwitchListTile|CupertinoSwitch)(\.adaptive)?\(' $feature_dirs --include='*.dart' | no_comments)"

report "non-adaptive spinner (use CircularProgressIndicator.adaptive(): the iOS activity indicator on Apple platforms)" \
  "$(grep -rn 'CircularProgressIndicator(' lib --include='*.dart' | no_comments)"

report "shrink-wrapped tap target (keep 48 x 48 dp: MaterialTapTargetSize.padded; draw smaller, never tap smaller)" \
  "$(grep -rn 'MaterialTapTargetSize.shrinkWrap' lib --include='*.dart' | no_comments)"

report "labelSmall (10 px) for text: thin glyphs, Arabic most of all, fall under 4.5:1 on screen; bodySmall (12) is the smallest" \
  "$(grep -rn 'textTheme.labelSmall' lib --include='*.dart' | no_comments)"

report "SnackBar built outside snackbar.dart (use AppMessenger.show / showUndoSnackbar: text only, 2 lines, an action stays)" \
  "$(grep -rnE '\bSnackBar\(' lib --include='*.dart' | grep -v 'lib/core/messaging/snackbar.dart' | no_comments)"

# A digits-only filter drops what an Arabic keyboard types (٠–٩): numeric
# fields go through AsciiDigitsFormatter / PriceFormatter, which turn those
# digits into 0–9 instead.
report "digits-only filter in lib/ (drops Arabic-Indic digits; use AsciiDigitsFormatter or PriceFormatter, lib/core/utils/formatters)" \
  "$(grep -rnE 'FilteringTextInputFormatter\.digitsOnly|allow\(\s*RegExp\(\s*r?(\x27|")\[0-9\](\x27|")' lib --include='*.dart' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# Money is shown one way: context.iqd (lib/core/utils/formatters/money.dart).
report "currency formatted outside money.dart (use context.iqd, lib/core/utils/formatters/money.dart)" \
  "$(grep -rnE 'NumberFormat\.(currency|simpleCurrency|compactCurrency|compactSimpleCurrency)\b' lib --include='*.dart' \
      | grep -vE '^lib/core/utils/formatters/money\.dart:' | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

report "showDialog in a feature (use showAppDialog or showConfirmDialog, lib/core/widgets/overlay/app_dialog.dart)" \
  "$(grep -rnE '(^|[^_A-Za-z0-9])showDialog\b' $feature_dirs --include='*.dart' | no_comments)"

# Paged lists go through AppPagedList (.claude/rules/pagination.md): its
# skeleton, failure-aware errors, empty state without Retry, end-of-list line
# and a pull that keeps the rows. A grid passes controller.defaultListDelegate.
report "PagedListView/PagingListener in a feature (use AppPagedList, lib/core/pagination/app_paged_list.dart)" \
  "$(grep -rnE '\b(PagedListView|PagingListener)\b' $feature_dirs --include='*.dart' | no_comments)"

# Network pictures go through CachedImage (.claude/rules/presentation.md):
# sized box before it loads, fade-in, 48 dp retry, decoded at the shown size.
report "network image outside CachedImage (use CachedImage(url), lib/core/widgets/image/cached_image.dart)" \
  "$(grep -rnE '\b(Image\.network|NetworkImage|CachedNetworkImage(Provider)?)\b' lib --include='*.dart' \
      | grep -v '^lib/core/widgets/image/' | no_comments)"

# A screen's side margin comes from ContentBox (16 on a phone, 24 on a tablet,
# capped past 1040), or TwoPane for list and details; a hand-typed margin
# stretches edge to edge on a tablet.
report "screen scrolls without ContentBox or TwoPane (wrap its scroll view: ContentBox(builder: (context, padding) => ListView(padding: padding, ...)), lib/core/widgets/layout/content_box.dart)" \
  "$(for f in $(find lib/features -path '*/presentation/screens/*.dart' ! -name '*.g.dart' 2>/dev/null); do
       grep -qE '\b(ListView|GridView|CustomScrollView|SingleChildScrollView|FormBody|ControlledHeightScreen)\b' "$f" \
         && ! grep -qE '\b(ContentBox|TwoPane)\b' "$f" && echo "$f"
     done)"

# A reusable (public) widget kind defined inside a feature is hidden from the
# next feature. It lives in lib/core/widgets (no business words) or
# lib/shared. Private `_Something` pieces of one screen are fine.
report "Field/Button/Dialog/Sheet/Card widget defined in a feature (move it to lib/core/widgets or lib/shared, or improve the existing one)" \
  "$(grep -rnE '^(abstract |final |base |sealed )?class [A-Z][A-Za-z0-9_]*(Field|Button|Dialog|Sheet|Card)\b' lib/features --include='*.dart' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# Offline (.claude/rules/session-networking.md "Offline"): only the network
# layer tells Reachability what a request saw, so the banner, the retry
# policy and the write guard agree with what the app really saw.
report "Reachability told about a request outside lib/core/network/ (DioConsumer reports every request itself)" \
  "$(grep -rnE '\.(answered|connectionFailed)\(\)' lib --include='*.dart' \
      | grep -vE '^lib/core/network/' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# One lifecycle listener for the whole app (lib/core/lifecycle/app_lifecycle.dart):
# background and back, long absences and "stale after" refreshes agree on
# one clock. Everything else subscribes to appLifecycleProvider.
report "AppLifecycleListener outside lib/core/lifecycle/ (subscribe to appLifecycleProvider: onResume, onLongResume, nextResume)" \
  "$(grep -rnE '\bAppLifecycleListener\(' lib --include='*.dart' \
      | grep -vE '^lib/core/lifecycle/' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# The last good answer of a read is kept only by repositories (cachedRead,
# lib/core/storage/read_cache.dart): it is keyed by the signed-in user and
# cleared on sign-out; a screen or data source keeping its own copy is not.
report "read cache used outside a repository (use cachedRead in data/repositories/, .claude/rules/data-layer.md \"Last good answer\")" \
  "$(grep -rnE '\b(cachedRead|CachedReads|ReadCache|readCacheProvider)\b' lib --include='*.dart' \
      | grep -vE '^lib/core/storage/read_cache(\.g)?\.dart:' \
      | grep -vE '^lib/core/session/session_notifier\.dart:' \
      | grep -vE '^lib/features/[^/]+/(data/repositories|di)/' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# Logging goes through AppLogger; only lib/core/observability/ uses the
# logger package.
report "package:logger used directly (use AppLogger, lib/core/observability/app_logger.dart)" \
  "$(grep -rnE "import 'package:logger/" lib --include='*.dart' \
      | grep -vE '^lib/core/observability/' \
      | no_comments)"

# Looks come from the theme, never typed in (.claude/rules/theming.md).
report "raw colour in a feature (use the theme's colours: Theme.of(context).colorScheme, context.appStatusColors)" \
  "$(src_files | perl_scan '\bColors\.[a-z]|\bColor\(0x')"

report "raw fontSize in a feature (use the text theme: Theme.of(context).textTheme)" \
  "$(src_files | perl_scan 'fontSize:\s*[0-9]')"

# Screens open through go_router; Navigator.pop to close a sheet is fine.
report "Navigator.push/pushNamed in a feature (use go_router: context.push / context.go with RouteNames)" \
  "$(src_files | perl_scan 'Navigator\.(?:push|pushNamed)\b|Navigator\.of\([^)]*\)\.push')"

# Back never loses work (.claude/rules/routing.md): a form with changes uses
# UnsavedChangesScope (the shared discard dialog, the iOS swipe, steps), never
# its own PopScope / WillPopScope.
report "PopScope/WillPopScope in a feature (use UnsavedChangesScope, lib/core/widgets/unsaved_changes_scope.dart)" \
  "$(src_files | perl_scan '\b(?:PopScope|WillPopScope)\b')"

# Every route's page is appPage (lib/router/page_transitions.dart): the
# platform's own transitions, zero time with reduced motion, a restoration id
# (process death), the splash handover. A GoRoute `builder:` or a raw
# MaterialPage/CupertinoPage falls back to a page without them.
report "route without appPage in lib/router (use pageBuilder: (context, state) => appPage(context, state, const XScreen()))" \
  "$(grep -rnE '\b(MaterialPage|CupertinoPage)(<[^>]*>)?\(|\bbuilder:\s*\(\s*\w+\s*,\s*\w+\s*\)\s*=>' lib/router --include='*.dart' \
      | grep -vE '^lib/router/page_transitions\.dart:' \
      | grep -vE '\.(g|freezed)\.dart:' | no_comments)"

# UI text lives in the strings files. Only UI code is checked: mock data and
# skeleton placeholders (*_placeholder.dart) hold Arabic sample data on purpose.
# Screens show async state only through AppAsyncView (.claude/rules/presentation.md,
# "Loading states"): .when/.whenData/.maybeWhen in a screen or widget wipes the data
# on a failed refresh and skips the loading timing. Inside ref.listen(...) (an
# action's AsyncError → snackbar) they stay allowed.
report "AsyncValue .when/.whenData/.maybeWhen in a feature screen or widget (use AppAsyncView, lib/core/widgets/state_ui/app_async_view.dart; ref.listen callbacks are fine)" \
  "$(find lib/features -path '*/presentation/screens/*' -name '*.dart' -o -path '*/presentation/widgets/*' -name '*.dart' 2>/dev/null \
      | grep -vE '\.(g|freezed)\.dart$' | sort | xargs -r perl -0777 -ne '
      # Blank out every ref.listen(...) / ref.listenManual(...) call, keeping the lines.
      my $src = $_;
      while ($src =~ /\bref\.listen(?:Manual)?\s*(?:<[^()]*>)?\s*\(/g) {
        my ($start, $i, $depth) = ($-[0], pos($src), 1);
        while ($depth && $i < length $src) {
          my $c = substr($src, $i++, 1);
          $depth++ if $c eq "(";
          $depth-- if $c eq ")";
        }
        my $call = substr($src, $start, $i - $start);
        $call =~ s/[^\n]/ /g;
        substr($src, $start, $i - $start) = $call;
        pos($src) = $i;
      }
      while ($src =~ /\.(?:when|whenData|maybeWhen)\s*(?:<[^()]*>)?\s*\(/g) {
        my $at = $-[0];
        my $pre = substr($src, 0, $at);
        next if $pre =~ m{//[^\n]*\z};
        my $line = 1 + ($pre =~ tr/\n//);
        my ($text) = (split /\n/, $_)[$line - 1];
        $text =~ s/^\s+//;
        print "$ARGV:$line: $text\n";
      }' || true)"

report "Arabic text typed into UI code (use the strings file: context.l10n, add-string skill)" \
  "$(src_files | grep -E '^lib/features/[^/]+/presentation/|^lib/shared/widgets/|^lib/shared/[^/]+/presentation/' \
      | grep -v '_placeholder\.dart$' \
      | perl_scan "['\"][^'\"]*[\\x{0600}-\\x{06FF}]")"

# Entrances: every entering item
# has its own id as its key, never its position: a list that gains an item
# at the top would otherwise shift every id. Only the call's own arguments
# count (nested widgets' keys don't).
report "StaggeredEnter without a key (give each entering item its id as its key, or use StaggeredEnter.wrapAll on keyed items)" \
  "$(find lib -name '*.dart' ! -name '*.g.dart' ! -name '*.freezed.dart' \
      ! -path 'lib/core/widgets/animation/staggered_enter.dart' | sort \
      | xargs -r perl -0777 -ne '
          while (/StaggeredEnter(\((?:[^()]++|(?1))*\))/g) {
            my ($args, $at) = ($1, $-[0]);
            my $line = 1 + (substr($_, 0, $at) =~ tr/\n//);
            my $top = substr($args, 1, -1);
            1 while $top =~ s/\((?:[^()]++)*\)//g;
            next if $top =~ /\bkey\s*:/;
            my $pre = substr($_, 0, $at);
            next if $pre =~ m{//[^\n]*\z};
            print "$ARGV:$line: StaggeredEnter(...) has no key\n";
          }' || true)"

# A button's or chip's label is plain Text: it takes the button's own colour
# and label style. CustomText sets the body colour itself (dark text on a
# filled button). Only the call's own child/label counts, not nested widgets.
report "CustomText as a button or chip label (use Text: it takes the button's own colour)" \
  "$(find lib -name '*.dart' ! -name '*.g.dart' ! -name '*.freezed.dart' ! -path 'lib/core/l10n/generated/*' | sort \
      | xargs -r perl -0777 -ne '
          while (/\b(?:[A-Z]\w*)?(?:Button|Chip|ButtonSegment)(?:<[^<>()]*>)?(?:\.\w+)?(\((?:[^()]++|(?1))*\))/g) {
            my ($args, $at, $end) = ($1, $-[0], $+[0]);
            my $top = substr($args, 1, -1);
            1 while $top =~ s/\([^()]*\)//g;
            if ($top =~ /\b(?:child|label)\s*:\s*(?:const\s+)?CustomText\b/) {
              my $pre = substr($_, 0, $at);
              unless ($pre =~ m{//[^\n]*\z}) {
                my $line = 1 + ($pre =~ tr/\n//);
                print "$ARGV:$line: label is CustomText\n";
              }
            }
            # Look inside too: a SegmentedButton holds ButtonSegments.
            pos($_) = $at + 1;
          }' || true)"

# Every MaterialApp, in the app and in tests, takes the one delegate list: a
# copy without the Kurdish delegates breaks Material widgets in an app that
# opens in Kurdish.
report "localizationsDelegates other than appLocalizationsDelegates (lib/core/l10n/l10n.dart)" \
  "$(grep -rnE 'localizationsDelegates:' lib test --include='*.dart' \
      | grep -vE '\.(g|freezed)\.dart:|lib/core/l10n/generated/' \
      | grep -v 'localizationsDelegates: appLocalizationsDelegates' | no_comments)"

# Kurdish that is really English: a value in app_ku.arb identical to its
# English one (bin/new_app.sh used to copy the English file). Values with no
# letters ("{n}", "%", numbers) don't count; real exceptions (brand names) are
# listed with a reason in lib/l10n/ku_same_as_en.txt.
if [[ -f lib/l10n/arb/app_ku.arb && -f lib/l10n/arb/app_en.arb ]]; then
  report "Kurdish string identical to English in lib/l10n/arb/app_ku.arb (translate it, add-string skill; a real exception such as a brand name goes in lib/l10n/ku_same_as_en.txt with its reason)" \
    "$(perl -CSD -MJSON::PP -e '
        sub load { local $/; open my $f, "<:raw", $_[0] or die; JSON::PP->new->utf8->decode(<$f>) }
        my ($en, $ku) = (load("lib/l10n/arb/app_en.arb"), load("lib/l10n/arb/app_ku.arb"));
        my %ok;
        if (open my $f, "<:encoding(UTF-8)", "lib/l10n/ku_same_as_en.txt") {
          while (<$f>) { s/#.*//; s/^\s+|\s+$//g; $ok{$_} = 1 if length }
        }
        for my $k (sort keys %$ku) {
          next if $k =~ /^@/ or $ok{$k} or !defined $en->{$k} or ref $ku->{$k};
          next unless $ku->{$k} eq $en->{$k};
          (my $words = $ku->{$k}) =~ s/\{[^{}]*\}//g;
          next unless $words =~ /\p{L}/;
          print "$k: \"$ku->{$k}\"\n";
        }' 2>&1)"
fi

# Tests (.claude/rules/testing.md). A skipped test protects nothing; the
# screenshot tag's skip lives in dart_test.yaml, not in a test file.
report "skip: in a test (make it pass, fix the code, or let bin/new_app.sh drop it with a // new_app: marker; .claude/rules/testing.md)" \
  "$(find test -name '*.dart' | sort | perl_scan '\bskip\s*:')"

report "Arabic-script text in find.text( in a feature test (find it with l10n.*, as login_screen_test.dart does; .claude/rules/testing.md)" \
  "$(find test/features -name '*.dart' 2>/dev/null | sort | xargs -r perl -CSD -0777 -ne '
      while (/find\.(?:text|textContaining)\(\s*(?:const\s+)?(?:r?(?:\x27[^\x27]*\x27|\x22[^\x22]*\x22)\s*)+/g) {
        my ($call, $at) = ($&, $-[0]);
        next unless $call =~ /[\x{0600}-\x{06FF}\x{0750}-\x{077F}\x{FB50}-\x{FDFF}\x{FE70}-\x{FEFF}]/;
        my $pre = substr($_, 0, $at);
        next if $pre =~ m{//[^\n]*\z};
        my $line = 1 + ($pre =~ tr/\n//);
        (my $one = $call) =~ s/\s+/ /g;
        print "$ARGV:$line: $one\n";
      }' || true)"

report "testAtScreenSizes test not named \"... no overflow\" in a feature test (one overflow test per screen; behaviour goes in its own testWidgets at the default size; .claude/rules/testing.md)" \
  "$(find test/features -name '*.dart' 2>/dev/null | sort | xargs -r perl -0777 -ne '
      while (/testAtScreenSizes\(\s*(.*?),\s*\(/sg) {
        my ($name, $at) = ($1, $-[0]);
        next if $name =~ /overflow/i;
        my $pre = substr($_, 0, $at);
        next if $pre =~ m{//[^\n]*\z};
        my $line = 1 + ($pre =~ tr/\n//);
        (my $one = $name) =~ s/\s+/ /g;
        print "$ARGV:$line: $one\n";
      }' || true)"

report "matchesGoldenFile in a test (whole-screen goldens break on font rendering; use renderScreen PNGs, test/helpers/render_screen.dart)" \
  "$(grep -rn 'matchesGoldenFile' test --include='*.dart' | no_comments)"

if [[ "$fail" -eq 0 ]]; then
  echo "OK: all architecture checks hold"
fi
exit "$fail"
