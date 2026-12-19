import 'dart:async';

import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/settings/appearance_actions.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:app/core/widgets/app_switch.dart';
import 'package:app/core/widgets/form_fields/custom_text_form_field.dart';
import 'package:app/core/widgets/layout/content_box.dart';
import 'package:app/core/widgets/overlay/app_dialog.dart';
import 'package:app/core/widgets/overlay/custom_modal_bottom_sheet.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// ───────────────────────────────────────────────────────────────────────────
/// ⚠️  PLACEHOLDER SCREEN — UI preview only, no real logic.
///
/// Every callback here is a no-op and every string is a `preview*` key in the
/// ARB files. It exists so the theme (four placeholder fonts, color scheme,
/// component themes, overlays) can be eyeballed in one scroll — flip the
/// language with the AppBar button and watch the display face switch
/// Playfair Display → Aref Ruqaa and the body face Work Sans → Tajawal.
///
/// TODO(placeholder): delete this file when building the real home screen, and
/// delete every `preview*` key from lib/l10n/arb/app_{en,ar}.arb
/// plus assets/images/jpeg/monstera.jpeg. Keep the AppBar actions if useful.
/// ───────────────────────────────────────────────────────────────────────────
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        title: CustomText(
          context.l10n.previewTitle,
          style: context.textTheme.titleLarge,
        ),
        actions: <Widget>[
          // Theme and language both change through AppearanceActions, so
          // each plays the same circular reveal from the tap.
          TapOrigin(
            builder: (context, origin) => IconButton(
              onPressed: () =>
                  unawaited(ref.toggleThemeMode(context, origin: origin())),
              icon: Icon(
                context.theme.brightness == Brightness.dark
                    ? Icons.light_mode
                    : Icons.dark_mode,
              ),
              tooltip: context.l10n.switchTheme,
            ),
          ),
          TapOrigin(
            builder: (context, origin) => IconButton(
              onPressed: () => unawaited(
                ref.changeLocale(
                  context,
                  Locale(isArabic ? 'en' : 'ar'),
                  origin: origin(),
                ),
              ),
              icon: const Icon(Icons.translate),
              tooltip: context.l10n.changeLanguage,
            ),
          ),
          IconButton(
            onPressed: () =>
                unawaited(ref.read(sessionProvider.notifier).logout()),
            icon: const Icon(Icons.logout),
            tooltip: context.l10n.logout,
          ),
        ],
      ),
      body: ContentBox(
        builder: (context, padding) => ListView(
          // Added to ContentBox's padding, which carries the bottom safe area.
          padding: padding + const EdgeInsets.symmetric(vertical: Insets.medium),
          children: const <Widget>[
            _TodaySection(),
            SizedBox(height: Insets.large),
            _DetailPreview(),
            SizedBox(height: Insets.large),
            _ComponentGallery(),
            SizedBox(height: Insets.large),
            _OverlayGallery(),
            SizedBox(height: Insets.extraLarge),
          ],
        ),
      ),
    );
  }
}

/// Exercises cardTheme + checkboxTheme.
class _TodaySection extends StatelessWidget {
  const _TodaySection();

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: context.l10n.previewTodayTitle,
      subtitle: context.l10n.previewTodaySubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: Insets.mediumAll,
            decoration: BoxDecoration(
              color: context.colorScheme.secondaryContainer,
              borderRadius: BorderSize.largeRadius,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.lightbulb_outline,
                  color: context.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: Insets.small),
                Expanded(
                  child: CustomText(
                    context.l10n.previewWinterTip,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Insets.medium),
          // Species names stay Latin in both languages — they're proper nouns.
          _RoomCard(
            room: context.l10n.previewLivingRoom,
            tasks: <(String, String)>[
              (context.l10n.previewWater, 'hoya australis'),
              (context.l10n.previewFeed, 'monstera siltepecana'),
            ],
          ),
          const SizedBox(height: Insets.medium),
          _RoomCard(
            room: context.l10n.previewKitchen,
            tasks: <(String, String)>[
              (context.l10n.previewWater, 'pilea peperomiodes'),
              (context.l10n.previewWater, 'hoya australis'),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final String room;
  final List<(String, String)> tasks;

  const _RoomCard({required this.room, required this.tasks});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: Insets.mediumAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CustomText(
              room,
              style: context.textTheme.titleMedium?.copyWith(
                color: context.colorScheme.primary,
              ),
            ),
            const SizedBox(height: Insets.small),
            for (final (action, plant) in tasks)
              // One node for screen readers: the checkbox is read with its
              // task, not as an unlabelled box.
              MergeSemantics(
                child: Row(
                  children: <Widget>[
                    Checkbox(value: true, onChanged: (_) {}),
                    const SizedBox(width: Insets.small),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          CustomText(
                            action,
                            style: context.textTheme.bodyLarge,
                          ),
                          CustomText(
                            plant,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Image beside a title/body column, then a scrolling chip strip.
class _DetailPreview extends StatelessWidget {
  const _DetailPreview();

  @override
  Widget build(BuildContext context) {
    final facts = <(IconData, String, String)>[
      (
        Icons.auto_awesome,
        context.l10n.previewMostPopular,
        context.l10n.previewMostPopularBody,
      ),
      (
        Icons.assignment_outlined,
        context.l10n.previewEasyCare,
        context.l10n.previewEasyCareBody,
      ),
      (
        Icons.park_outlined,
        context.l10n.previewFaux,
        context.l10n.previewFauxBody,
      ),
    ];

    return _Section(
      title: context.l10n.previewDetailTitle,
      subtitle: context.l10n.previewDetailSubtitle,
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderSize.extraLargeRadius,
                child: Image.asset(
                  'assets/images/jpeg/monstera.jpeg',
                  width: context.width * 0.5,
                  height: context.width * 0.8,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: Insets.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CustomText(
                      context.l10n.previewPlantName,
                      style: context.textTheme.titleLarge?.copyWith(
                        color: context.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: Insets.small),
                    CustomText(
                      context.l10n.previewPlantBody,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Insets.medium),
          // A few cards: as tall as their text needs (Arabic's taller
          // lines, large text), all the same height.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Insets.small,
                children: <Widget>[
                  for (final (icon, title, body) in facts)
                    Container(
                      width: 180,
                      padding: Insets.mediumAll,
                      decoration: BoxDecoration(
                        color: context.colorScheme.secondaryContainer,
                        borderRadius: BorderSize.largeRadius,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            icon,
                            size: IconSize.small,
                            color: context.colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(height: Insets.extraSmall),
                          CustomText(
                            title,
                            style: context.textTheme.titleSmall,
                          ),
                          CustomText(
                            body,
                            style: context.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every themed component in one place, all callbacks inert.
class _ComponentGallery extends ConsumerWidget {
  const _ComponentGallery();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Section(
      title: context.l10n.previewComponentsTitle,
      subtitle: context.l10n.previewComponentsSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CustomTextFormField(controller: null, hintText: context.l10n.search),
          const SizedBox(height: Insets.medium),
          Wrap(
            spacing: Insets.small,
            runSpacing: Insets.small,
            children: <Widget>[
              ActionChip(
                avatar: const Icon(Icons.info_outline, size: IconSize.small),
                label: Text(context.l10n.previewAssist),
                onPressed: () {},
              ),
              FilterChip(
                label: Text(context.l10n.previewFilter),
                selected: true,
                onSelected: (_) {},
              ),
              InputChip(
                label: Text(context.l10n.previewSuggestion),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: Insets.medium),
          FilledButton(
            onPressed: () {},
            child: Text(context.l10n.previewFilledButton),
          ),
          const SizedBox(height: Insets.small),
          OutlinedButton(
            onPressed: () {},
            child: Text(context.l10n.previewOutlinedButton),
          ),
          const SizedBox(height: Insets.small),
          Align(
            child: TextButton(
              onPressed: () {},
              child: Text(context.l10n.previewTextButton),
            ),
          ),
          const SizedBox(height: Insets.medium),
          // Platform names are proper nouns — untranslated on purpose.
          SegmentedButton<int>(
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 0, label: Text('Android')),
              ButtonSegment<int>(value: 1, label: Text('Web')),
              ButtonSegment<int>(value: 2, label: Text('Linux')),
            ],
            selected: const <int>{0},
            onSelectionChanged: (_) {},
          ),
          const SizedBox(height: Insets.small),
          AppSwitch(
            label: context.l10n.vibration,
            subtitle: context.l10n.vibrationHint,
            value: ref.watch(
              settingsProvider.select((s) => s.hapticsEnabled),
            ),
            onChanged: (on) => unawaited(
              ref.read(settingsProvider.notifier).setHapticsEnabled(on),
            ),
          ),
          const SizedBox(height: Insets.small),
          const LinearProgressIndicator(value: 0.4),
          const SizedBox(height: Insets.medium),
          Align(
            child: FloatingActionButton(
              onPressed: () {},
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}

/// The themed surfaces that only exist once something is tapped — without
/// these triggers `dialogTheme`, `snackBarTheme` and `bottomSheetTheme` can't
/// be eyeballed at all.
class _OverlayGallery extends StatelessWidget {
  const _OverlayGallery();

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: context.l10n.previewOverlaysTitle,
      subtitle: context.l10n.previewOverlaysSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          OutlinedButton(
            onPressed: () => unawaited(_showDialog(context)),
            child: Text(context.l10n.previewDialog),
          ),
          const SizedBox(height: Insets.small),
          OutlinedButton(
            onPressed: () => unawaited(_showSheet(context)),
            child: Text(context.l10n.previewBottomSheet),
          ),
          const SizedBox(height: Insets.medium),
          // One per MessageType: the theme owns the shape, AppMessenger still
          // owns the colors.
          Wrap(
            spacing: Insets.small,
            runSpacing: Insets.small,
            children: <Widget>[
              for (final MessageType type in MessageType.values)
                ActionChip(
                  label: Text(type.name),
                  onPressed: () => AppMessenger.show(
                    context.l10n.previewSnackMessage(type.name),
                    type: type,
                  ),
                ),
              // A snackbar with an action: it stays until Undo or close.
              ActionChip(
                label: Text(context.l10n.undo),
                onPressed: () => unawaited(
                  showUndoSnackbar(
                    context.l10n.previewItemRemoved,
                    onUndo: () {},
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showDialog(BuildContext context) => showAppDialog<void>(
    context,
    builder: (BuildContext context) => AlertDialog(
      title: CustomText(context.l10n.previewDialogTitle),
      content: CustomText(context.l10n.previewDialogBody),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
      ],
    ),
  );

  Future<void> _showSheet(BuildContext context) => customModalBottomSheet<void>(
    context,
    height: 280,
    showDragHandle: true,
    child: ListView(
      padding: Insets.mediumAll,
      children: <Widget>[
        CustomText(
          context.l10n.previewRooms,
          style: context.textTheme.titleMedium,
        ),
        const Divider(),
        for (final String room in <String>[
          context.l10n.previewLivingRoom,
          context.l10n.previewKitchen,
          context.l10n.previewBalcony,
        ])
          AppListTile(
            leading: const Icon(Icons.local_florist_outlined),
            title: CustomText(room),
            subtitle: CustomText(context.l10n.previewPlantCount(3)),
            onTap: () {},
          ),
      ],
    ),
  );
}

/// Shared heading + body wrapper so the sections line up.
class _Section extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _Section({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CustomText(title, style: context.textTheme.titleLarge),
        CustomText(
          subtitle,
          style: context.textTheme.bodySmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Insets.medium),
        child,
      ],
    );
  }
}
