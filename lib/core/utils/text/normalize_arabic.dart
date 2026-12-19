/// One spelling for search: what the user types and what is searched are
/// both passed through this, so "مدرسة", "مدرسه" and "مَدرسة" match.
///
/// - أ إ آ → ا, ة → ه, ى → ي, ؤ → و, ئ → ي
/// - Kurdish ک → ك and ی → ي
/// - tatweel (ـ) and diacritics (harakat, shadda, sukun, superscript alef)
///   are removed.
///
/// Pure; Latin text and digits pass through unchanged. Used by any filter on
/// the device ([matchesSearch]). A query sent to the server goes as typed,
/// unless the backend asks for it normalised
/// (`ApiEnvelope.normalizeSearchQuery`): a backend that doesn't normalise its
/// own data would otherwise match less ("مدرسة" sent as "مدرسه").
String normalizeArabic(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    if (_removed(rune)) continue;
    out.writeCharCode(_replaced[rune] ?? rune);
  }
  return out.toString();
}

/// Whether [text] contains [query], ignoring the spelling differences
/// [normalizeArabic] removes and Latin letter case. An empty query matches.
bool matchesSearch(String text, String query) {
  final q = normalizeArabic(query).trim().toLowerCase();
  if (q.isEmpty) return true;
  return normalizeArabic(text).toLowerCase().contains(q);
}

const _replaced = <int, int>{
  0x0623: 0x0627, // أ → ا
  0x0625: 0x0627, // إ → ا
  0x0622: 0x0627, // آ → ا
  0x0629: 0x0647, // ة → ه
  0x0649: 0x064A, // ى → ي
  0x0624: 0x0648, // ؤ → و
  0x0626: 0x064A, // ئ → ي
  0x06A9: 0x0643, // Kurdish ک → ك
  0x06CC: 0x064A, // Kurdish ی → ي
};

bool _removed(int rune) =>
    rune == 0x0640 || // tatweel ـ
    (rune >= 0x064B && rune <= 0x065F) || // harakat, shadda, sukun, …
    rune == 0x0670; // superscript alef
