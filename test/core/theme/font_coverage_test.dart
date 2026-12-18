import 'dart:convert';
import 'dart:io';

import 'package:app/core/theme/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every character a shipped language shows must be in the fonts that
/// language uses (both faces of `AppFontScheme.of(locale)`, every weight).
/// A missing glyph draws as an empty box, or in a fallback font that doesn't
/// match. Reads each font file's `cmap` table: the same lookup the text engine
/// uses to find a glyph.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each language\'s fonts have every letter its strings use', () async {
    final manifest =
        (json.decode(await rootBundle.loadString('FontManifest.json'))
                as List<dynamic>)
            .cast<Map<String, dynamic>>();
    final assetsOf = {
      for (final family in manifest)
        family['family'] as String: [
          for (final font in (family['fonts'] as List<dynamic>))
            (font as Map<String, dynamic>)['asset'] as String,
        ],
    };
    final cmaps = <String, _Cmap>{};
    final problems = <String>[];

    final arbs = Directory(
      'lib/l10n/arb',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.arb'));
    for (final arb in arbs) {
      final strings =
          json.decode(arb.readAsStringSync()) as Map<String, dynamic>;
      final language =
          strings['@@locale'] as String? ??
          RegExp(r'app_(\w+)\.arb$').firstMatch(arb.path)!.group(1)!;
      final shown = _shownCharacters(strings);
      final scheme = AppFontScheme.of(Locale(language));
      for (final family in {scheme.display, scheme.body}) {
        final assets = assetsOf[family];
        if (assets == null) {
          problems.add('$language: font family $family is not in pubspec.yaml');
          continue;
        }
        for (final asset in assets) {
          final cmap = cmaps[asset] ??= _Cmap.parse(
            await rootBundle.load(asset),
          );
          final missing = shown.where((c) => !cmap.has(c)).toList()..sort();
          if (missing.isNotEmpty) {
            problems.add(
              '$language: ${asset.split('/').last} has no glyph for '
              '${missing.map(_describe).join(' ')}',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}

/// Code points of every user-visible string, without ICU syntax
/// (`{name}`, `{n, plural, =1{` ... `}`), spaces and invisible format marks.
Set<int> _shownCharacters(Map<String, dynamic> strings) {
  final shown = <int>{};
  for (final entry in strings.entries) {
    if (entry.key.startsWith('@') || entry.value is! String) continue;
    final text = (entry.value as String)
        .replaceAll(RegExp(r'\{\s*\w+\s*\}'), '')
        .replaceAll(
          RegExp(r'\{\s*\w+\s*,\s*(plural|select|selectordinal)\s*,'),
          '',
        )
        .replaceAll(RegExp(r'(=\d+|\b\w+)\s*\{'), '')
        .replaceAll(RegExp('[{}]'), '');
    for (final rune in text.runes) {
      if (_invisible.contains(rune) ||
          String.fromCharCode(rune).trim().isEmpty) {
        continue;
      }
      shown.add(rune);
    }
  }
  return shown;
}

/// Format characters the text engine handles without a glyph (zero-width
/// joiners and direction marks).
const _invisible = {
  0x200C,
  0x200D,
  0x200E,
  0x200F,
  0x061C,
  0x2066,
  0x2067,
  0x2068,
  0x2069,
};

String _describe(int c) =>
    '${String.fromCharCode(c)} (U+${c.toRadixString(16).toUpperCase().padLeft(4, '0')})';

/// The Unicode → glyph map of a TrueType/OpenType font (cmap formats 4 and 12).
class _Cmap {
  _Cmap(this._format, this._data, this._offset);

  final int _format;
  final ByteData _data;
  final int _offset;

  static _Cmap parse(ByteData font) {
    final tables = font.getUint16(4);
    for (var i = 0; i < tables; i++) {
      final record = 12 + i * 16;
      final tag = String.fromCharCodes(
        Uint8List.sublistView(font, record, record + 4),
      );
      if (tag != 'cmap') continue;
      final cmap = font.getUint32(record + 8);
      final subtables = font.getUint16(cmap + 2);
      int? best4;
      int? best12;
      for (var j = 0; j < subtables; j++) {
        final enc = cmap + 4 + j * 8;
        final platform = font.getUint16(enc);
        final encoding = font.getUint16(enc + 2);
        final at = cmap + font.getUint32(enc + 4);
        final format = font.getUint16(at);
        final unicode =
            platform == 0 ||
            (platform == 3 && (encoding == 1 || encoding == 10));
        if (!unicode) continue;
        if (format == 12) best12 ??= at;
        if (format == 4) best4 ??= at;
      }
      if (best12 != null) return _Cmap(12, font, best12);
      if (best4 != null) return _Cmap(4, font, best4);
    }
    throw StateError('font has no Unicode cmap (format 4 or 12)');
  }

  bool has(int c) => _format == 12 ? _has12(c) : _has4(c);

  bool _has12(int c) {
    final groups = _data.getUint32(_offset + 12);
    for (var i = 0; i < groups; i++) {
      final g = _offset + 16 + i * 12;
      final start = _data.getUint32(g);
      final end = _data.getUint32(g + 4);
      if (c >= start && c <= end) {
        return _data.getUint32(g + 8) + (c - start) != 0;
      }
    }
    return false;
  }

  bool _has4(int c) {
    if (c > 0xFFFF) return false;
    final segments = _data.getUint16(_offset + 6) ~/ 2;
    final ends = _offset + 14;
    final starts = ends + segments * 2 + 2;
    final deltas = starts + segments * 2;
    final rangeOffsets = deltas + segments * 2;
    for (var i = 0; i < segments; i++) {
      if (c > _data.getUint16(ends + i * 2)) continue;
      final start = _data.getUint16(starts + i * 2);
      if (c < start) return false;
      final delta = _data.getInt16(deltas + i * 2);
      final rangeOffset = _data.getUint16(rangeOffsets + i * 2);
      if (rangeOffset == 0) return (c + delta) & 0xFFFF != 0;
      final glyphAt = rangeOffsets + i * 2 + rangeOffset + (c - start) * 2;
      final glyph = _data.getUint16(glyphAt);
      return glyph != 0 && (glyph + delta) & 0xFFFF != 0;
    }
    return false;
  }
}
