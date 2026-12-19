// The app declares only the permissions it uses (UX step 9, decided
// 2026-12-19). Android needs only INTERNET: photos come from the system
// photo picker. iOS keeps two purpose strings: the photo library (image
// picker; image_picker 1.2.4's README says App Store policy needs it even
// when the picker never prompts) and the camera, which the same plugin's
// code can ask for. Each purpose string is localised in en, ar and ckb,
// bundled through the Xcode project, and says the real reason.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

const _iosPurposes = {
  'NSCameraUsageDescription',
  'NSPhotoLibraryUsageDescription',
};

Map<String, String> _strings(String lang) => {
  for (final m in RegExp(
    r'^"(\w+)"\s*=\s*"(.*)";\s*$',
    multiLine: true,
  ).allMatches(_read('ios/Runner/$lang.lproj/InfoPlist.strings')))
    m[1]!: m[2]!,
};

void main() {
  test('Android declares INTERNET and nothing else', () {
    final manifest = _read('android/app/src/main/AndroidManifest.xml');
    final declared = RegExp(
      r'<uses-permission\s+android:name="([^"]+)"',
    ).allMatches(manifest).map((m) => m[1]).toList();
    expect(declared, ['android.permission.INTERNET']);
  });

  test('iOS declares only the purpose strings it needs', () {
    final plist = _read('ios/Runner/Info.plist');
    final declared = RegExp(
      r'<key>(NS\w+UsageDescription)</key>',
    ).allMatches(plist).map((m) => m[1]).toSet();
    expect(declared, _iosPurposes);
    expect(plist, isNot(contains('This app needs access')));
  });

  for (final lang in ['en', 'ar', 'ckb']) {
    test('$lang: every purpose string is there, says why, and is '
        'translated', () {
      final strings = _strings(lang);
      expect(strings.keys.toSet(), _iosPurposes);
      for (final MapEntry(:key, :value) in strings.entries) {
        expect(value.trim(), isNotEmpty, reason: key);
        if (lang != 'en') {
          expect(value, isNot(_strings('en')[key]), reason: '$lang $key');
        }
      }
    });
  }

  test('the localised strings are bundled and the languages declared', () {
    final project = _read('ios/Runner.xcodeproj/project.pbxproj');
    for (final lang in ['en', 'ar', 'ckb']) {
      expect(project, contains('path = $lang.lproj/InfoPlist.strings;'));
    }
    expect(project, contains('InfoPlist.strings in Resources */,'));
    final plist = _read('ios/Runner/Info.plist');
    final languages = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)?[1];
    expect(languages, isNotNull);
    for (final lang in ['ar', 'ckb', 'en']) {
      expect(languages, contains('<string>$lang</string>'));
    }
  });
}
