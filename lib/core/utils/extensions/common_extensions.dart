import 'dart:async';

import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/locale.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/formatters/iraqi_phone.dart';
import 'package:flutter/material.dart';
import 'package:form_validator/form_validator.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

// `sizeOf`, not `MediaQuery.of(…).size`: a widget reading the width
// rebuilds only when the size changes, not on every keyboard / inset /
// text-scale change.
extension DeviceHeight on BuildContext {
  double get height => MediaQuery.sizeOf(this).height;
}

extension DeviceWidth on BuildContext {
  double get width => MediaQuery.sizeOf(this).width;
}

extension ReduceMotionX on BuildContext {
  /// The OS asks for less motion (Android "Remove animations", or iOS
  /// Reduce Motion via [ReduceMotionScope]). Skip decorative motion; keep
  /// state changes instant.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}

extension ValidatorX on BuildContext {
  ValidationBuilder get validator {
    final locale = AppFormValidatorLocale(this);
    return ValidationBuilder(
      requiredMessage: locale.required(),
      locale: locale,
    );
  }
}

extension FormStateX on GlobalKey<FormState> {
  /// Checks every field. When one is wrong, it scrolls the first wrong field
  /// (in the form's order, top to bottom) into view and puts focus on it;
  /// Flutter's `Form` reads that same field's error to screen readers.
  /// Returns whether the form can be sent.
  bool submit() {
    final form = currentState;
    if (form == null) return false;
    final wrong = form.validateGranularly();
    if (wrong.isEmpty) return true;
    final field = wrong.first.context;
    unawaited(
      Scrollable.ensureVisible(
        field,
        alignment: 0.2,
        duration: field.reduceMotion ? Duration.zero : Time.small,
        curve: Motion.standard,
      ),
    );
    _focusableIn(field)?.requestFocus();
    return false;
  }

  /// The first node under [context] the user could focus (the text field,
  /// the dropdown button), skipping wrappers such as `ValidateOnLeave`.
  static FocusNode? _focusableIn(BuildContext context) {
    FocusNode? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget is Focus) {
        Element? child;
        element.visitChildElements((c) => child ??= c);
        final node = child == null
            ? null
            : Focus.maybeOf(child!, createDependency: false);
        if (node != null &&
            node.canRequestFocus &&
            !node.skipTraversal &&
            node is! FocusScopeNode) {
          found = node;
          return;
        }
      }
      element.visitChildElements(visit);
    }

    (context as Element).visitChildElements(visit);
    return found;
  }
}

extension ValueNotifierUpdated<T> on ValueNotifier<T> {
  void update(T newValue) => value = newValue;

  void updateNullable(T? newValue) {
    if (newValue != null) value = newValue;
  }
}

extension IraqiPhoneX on ValidationBuilder {
  /// The one Iraqi mobile check ([IraqiPhone.isValid]): `07XX XXX XXXX` as
  /// typed, pasted (`+9647…`) or in Arabic-Indic digits. A phone field is
  /// `PhoneFormField`, which already checks itself; this is for a number
  /// inside another field.
  ValidationBuilder iraqiPhoneNumber(BuildContext context) => add(
    (v) => IraqiPhone.isValid(IraqiPhone.normalize(v ?? ''))
        ? null
        : context.l10n.validatorPhoneNumber,
  );
}

extension AppLocalizationsExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
  String get locale => l10n.localeName;
}

/// Languages written right to left (Kurdish Sorani included).
const _rtlLanguages = {'ar', 'ku', 'ckb', 'fa', 'ur', 'he'};

extension LocaleDirectionX on WidgetRef {
  TextDirection get direction {
    final code = watch(settingsProvider).localeCode;
    return _rtlLanguages.contains(code) ? TextDirection.rtl : TextDirection.ltr;
  }
}

extension OppesitLocaleDirectionX on WidgetRef {
  TextDirection get oppesitDirection {
    final code = watch(settingsProvider).localeCode;
    return _rtlLanguages.contains(code) ? TextDirection.ltr : TextDirection.rtl;
  }
}
