// Rule: every request tells the server the language the app shows now
// (lib/core/network/language_header.dart): the one chosen in settings, else
// the phone's, read per request so a switch applies at once.
import 'package:app/core/network/api_headers.dart';
import 'package:app/core/network/language_header.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_http.dart';

final _refProvider = Provider<Ref>((ref) => ref);

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
  });

  (FakeHttp, Dio) dioWithHeader({List<Locale> phone = const []}) {
    final http = FakeHttp({'/x': const FakeReply(200, {})});
    final dio = http.dio
      ..interceptors.add(
        LanguageHeader(container.read(_refProvider), phoneLocales: () => phone),
      );
    return (http, dio);
  }

  String? sentLanguage(FakeHttp http) =>
      http.requests.last.headers[ApiHeaders.acceptLanguage] as String?;

  test('no language chosen: the phone language the app ships', () async {
    final (http, dio) = dioWithHeader(
      phone: const [Locale('fr'), Locale('ckb'), Locale('en')],
    );
    await dio.get<dynamic>('/x');
    expect(sentLanguage(http), 'ku');
  });

  test('follows a language change at once, on the same Dio', () async {
    final (http, dio) = dioWithHeader(phone: const [Locale('en')]);
    final settings = container.read(settingsProvider.notifier);

    await settings.setLocale(const Locale('ar'));
    await dio.get<dynamic>('/x');
    expect(sentLanguage(http), 'ar');

    await settings.setLocale(const Locale('en'));
    await dio.get<dynamic>('/x');
    expect(sentLanguage(http), 'en');

    await settings.setLocale(null);
    await dio.get<dynamic>('/x');
    expect(sentLanguage(http), 'en'); // back to the phone's
  });

  test('a request that sets the header itself keeps its own', () async {
    final (http, dio) = dioWithHeader(phone: const [Locale('ar')]);
    await dio.get<dynamic>(
      '/x',
      options: Options(headers: {ApiHeaders.acceptLanguage: 'en'}),
    );
    expect(sentLanguage(http), 'en');
  });
}
