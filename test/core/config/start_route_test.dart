import 'package:app/core/config/debug_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveStartRoute (INITIAL_ROUTE)', () {
    test('debug build with a path gives the path', () {
      expect(resolveStartRoute(debug: true, raw: '/settings'), '/settings');
    });
    test('release build gives null', () {
      expect(resolveStartRoute(debug: false, raw: '/settings'), isNull);
    });
    test('empty value gives null', () {
      expect(resolveStartRoute(debug: true, raw: ''), isNull);
    });
    test('a value without a leading / gives null', () {
      expect(resolveStartRoute(debug: true, raw: 'settings'), isNull);
    });
  });
}
