import 'dart:ui';

import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/api_headers.dart';
import 'package:app/core/network/clients_lib.dart';
import 'package:app/core/settings/app_settings_provider.dart';

/// Tells the server which language the user reads: `Accept-Language` on every
/// request, so its messages come back in that language.
///
/// The value is read when each request starts, so a language change in
/// settings applies to the very next call, with no restart and no new Dio.
/// It is the language the app shows ([shownAppLocale]: chosen in settings,
/// else the phone's), spelled by [ApiEnvelope.languageTag]. A request that
/// sets the header itself keeps its own.
class LanguageHeader extends Interceptor {
  LanguageHeader(this._ref, {this.phoneLocales});

  final Ref _ref;

  /// Tests only: the phone's languages; default the platform's.
  final List<Locale> Function()? phoneLocales;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final chosen = _ref.read(settingsProvider).localeCode;
    final locale = shownAppLocale(chosen, phone: phoneLocales?.call());
    options.headers.putIfAbsent(
      ApiHeaders.acceptLanguage,
      () => ApiEnvelope.languageTag(locale.languageCode),
    );
    super.onRequest(options, handler);
  }
}
