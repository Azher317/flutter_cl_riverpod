// Rule: search ignores Arabic spelling differences (the step-4 brief's
// table): أ إ آ → ا, ة → ه, ى → ي, ؤ → و, ئ → ي, Kurdish ک → ك and ی → ي,
// tatweel and diacritics removed. Applied to the query before it is sent and
// to client-side filters.
import 'package:app/core/utils/text/normalize_arabic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeArabic', () {
    for (final (name, input, expected) in [
      ('hamza above alef', 'أحمد', 'احمد'),
      ('hamza below alef', 'إسلام', 'اسلام'),
      ('madda alef', 'آمنة', 'امنه'),
      ('taa marbuta', 'مدرسة', 'مدرسه'),
      ('alef maqsura', 'مستشفى', 'مستشفي'),
      ('waw with hamza', 'مؤسسة', 'موسسه'),
      ('yaa with hamza', 'بيئة', 'بييه'),
      ('tatweel', 'شـــارع', 'شارع'),
      ('diacritics', 'مَدْرَسَةٌ', 'مدرسه'),
      ('shadda', 'محمّد', 'محمد'),
      ('superscript alef', 'هٰذا', 'هذا'),
      ('Kurdish kaf', 'کوردستان', 'كوردستان'),
      ('Kurdish yeh', 'هەولێری', 'هەولێري'),
      ('Latin and digits unchanged', 'Mall 24', 'Mall 24'),
      ('empty', '', ''),
    ]) {
      test(name, () => expect(normalizeArabic(input), expected));
    }
  });

  group('matchesSearch', () {
    for (final (text, query, expected) in [
      ('مدرسة النور', 'مدرسه', true),
      ('مَدرسة النور', 'مدرسة', true),
      ('كوردستان', 'کورد', true),
      ('Northern Branch', 'north', true),
      ('مستشفى', '  مستشفي ', true),
      ('مدرسة', 'مسجد', false),
      ('anything', '', true),
    ]) {
      test('"$text" ∋ "$query": $expected', () {
        expect(matchesSearch(text, query), expected);
      });
    }
  });
}
