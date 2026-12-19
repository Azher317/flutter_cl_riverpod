import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/convertors/nullable_date_time_convertor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A search query goes to the server as typed (trimmed): a backend that
  // doesn't normalise its own data would match less if "مدرسة" went out as
  // "مدرسه". The switch is for a backend that asks for normalised queries.
  group('ApiEnvelope.searchQuery', () {
    test('is off by default: the query is sent as typed, trimmed', () {
      expect(ApiEnvelope.normalizeSearchQuery, isFalse);
      expect(ApiEnvelope.searchQuery(' مدرسة '), 'مدرسة');
      expect(ApiEnvelope.searchQuery('أحمد'), 'أحمد');
    });
    test('with the switch on, Arabic spelling is normalised', () {
      expect(ApiEnvelope.searchQuery(' مدرسة ', normalize: true), 'مدرسه');
      expect(ApiEnvelope.searchQuery('أحمد', normalize: true), 'احمد');
    });
  });

  group('ApiEnvelope.data', () {
    test('unwraps {data}', () {
      expect(ApiEnvelope.data({'data': 1, 'message': ''}), 1);
    });
    test('a bare payload passes through', () {
      expect(ApiEnvelope.data([1, 2]), [1, 2]);
      expect(ApiEnvelope.data({'id': 3}), {'id': 3});
    });
  });

  group('ApiEnvelope.fieldErrors', () {
    test(
      'reads {errors: {field: text | [text, ...]}}, top level or in error',
      () {
        expect(
          ApiEnvelope.fieldErrors({
            'errors': {
              'phone': 'Already used',
              'name': ['Too short', 'Second'],
            },
          }),
          {'phone': 'Already used', 'name': 'Too short'},
        );
        expect(
          ApiEnvelope.fieldErrors({
            'error': {
              'errors': {'email': 'Taken'},
            },
          }),
          {'email': 'Taken'},
        );
      },
    );

    test('same filters as errorMessage: no markup, no dumps, JSON only', () {
      expect(
        ApiEnvelope.fieldErrors({
          'errors': {
            'a': '<b>x</b>',
            'b': 'x' * 201,
            'c': '  ',
            'd': 3,
            'e': ['<i>', 'Readable'],
            'f': 'Fine',
          },
        }),
        {'e': 'Readable', 'f': 'Fine'},
      );
      expect(ApiEnvelope.fieldErrors('errors: phone'), isEmpty);
      expect(ApiEnvelope.fieldErrors({'errors': 'phone bad'}), isEmpty);
      expect(ApiEnvelope.fieldErrors(null), isEmpty);
    });
  });

  test('ApiEnvelope.languageTag: the app code as is by default', () {
    expect(ApiEnvelope.languageTag('ar'), 'ar');
    expect(ApiEnvelope.languageTag('ku'), 'ku');
  });

  test('ApiEnvelope.page reads items and the total', () {
    final page = ApiEnvelope.page<int>({
      'items': [
        {'id': 1},
        {'id': 2},
      ],
      'totalCount': 9,
    }, (j) => j['id'] as int);
    expect(page.result, [1, 2]);
    expect(page.total, 9);
  });

  group('NullableDateTimeConvertor', () {
    const c = NullableDateTimeConvertor();
    test('a date-time without a zone is read as UTC', () {
      final d = c.fromJson('2026-11-19T10:00:00')!;
      expect(d.isUtc, isTrue);
      expect(d.hour, 10);
    });
    test('an explicit zone is kept', () {
      expect(c.fromJson('2026-11-19T10:00:00+03:00')!.toUtc().hour, 7);
      expect(c.fromJson('2026-11-19T10:00:00Z')!.isUtc, isTrue);
    });
    test('blank or broken input is null, never a crash', () {
      expect(c.fromJson(null), isNull);
      expect(c.fromJson(' '), isNull);
      expect(c.fromJson('not a date'), isNull);
    });
  });
}
