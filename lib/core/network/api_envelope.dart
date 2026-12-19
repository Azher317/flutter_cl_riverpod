import 'package:app/core/network/paginated.dart';
import 'package:app/core/utils/text/normalize_arabic.dart';

/// How this app's backend wraps its answers: the ONE file to rewrite for a
/// new backend.
///
/// At the start of a project, read the backend's API docs (Swagger or its
/// guide) and make these functions match how it answers. Nothing else
/// in `core/` knows the backend's shape: [DioConsumer] unwraps every success
/// with [data], [NetworkErrorMapper] reads error text with [errorMessage] and
/// [fieldErrors], paged data sources parse pages with [page], and
/// `LanguageHeader` names the language with [languageTag], and search boxes
/// send their text through [searchQuery].
///
/// The defaults below fit a backend that answers
/// - success: `{"data": <payload>, "message": "..."}`, or the bare payload;
/// - error: `{"message": "..."}` or `{"error": {"message": "..."}}`;
/// - field errors: `{"errors": {"phone": "...", "name": ["...", "..."]}}`
///   (also inside `"error"`);
/// - page: `{"items": [...], "totalCount": 42}`;
/// - language: `Accept-Language: ar` / `en` / `ku`.
abstract final class ApiEnvelope {
  /// The payload of a successful response, with any wrapper removed.
  ///
  /// Default: a JSON object with a `data` key is unwrapped; anything else is
  /// already the payload. If your backend never wraps, return [body].
  static Object? data(Object? body) {
    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }

  /// The short, user-facing message in an error body, or `null`.
  ///
  /// Only text inside a JSON object is ever read. A plain-text or HTML body
  /// is never returned: it is not meant for a user and may hold secrets.
  static String? errorMessage(Object? body) {
    if (body is! Map) return null;
    final error = body['error'];
    return _userText(
      body['message'] ?? (error is Map ? error['message'] : null),
    );
  }

  /// Field name → short message from an error body (a 422, or a 400 that
  /// names fields), or empty. A field with a list keeps its first readable
  /// message. Same filters as [errorMessage]: JSON only, no markup, no dumps.
  static Map<String, String> fieldErrors(Object? body) {
    if (body is! Map) return const {};
    final error = body['error'];
    final raw = body['errors'] ?? (error is Map ? error['errors'] : null);
    if (raw is! Map) return const {};
    final result = <String, String>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (key is! String || key.trim().isEmpty) continue;
      final text = value is List
          ? value.map(_userText).nonNulls.firstOrNull
          : _userText(value);
      if (text != null) result[key.trim()] = text;
    }
    return result;
  }

  /// [raw] when it is a short, plain sentence a user may read; else `null`.
  static String? _userText(Object? raw) {
    if (raw is! String) return null;
    final message = raw.trim();
    if (message.isEmpty || message.length > maxMessageLength) return null;
    if (message.contains('<')) return null; // markup, not a sentence
    return message;
  }

  /// The `Accept-Language` value for the app's language [appCode] (`ar`,
  /// `en`, `ku`). Default: the code as is. A backend that wants another tag
  /// (`ckb` for Sorani Kurdish, say) changes only this.
  static String languageTag(String appCode) => appCode;

  /// Whether a search query goes to the server with its Arabic spelling
  /// normalised ([normalizeArabic]: أ→ا, ة→ه, …). Default off: the query is
  /// sent as typed (trimmed), because a backend that doesn't normalise its own
  /// data would match less ("مدرسة" sent as "مدرسه" misses "مدرسة"). Turn it
  /// on only when the backend's docs say it normalises both sides the same way.
  static const normalizeSearchQuery = false;

  /// The search text to send for what the user typed ([typed]). [normalize]
  /// is only for tests; the app always uses [normalizeSearchQuery].
  static String searchQuery(
    String typed, {
    bool normalize = normalizeSearchQuery,
  }) => (normalize ? normalizeArabic(typed) : typed).trim();

  /// Longer than this, a "message" is a dump, not a sentence for a user.
  static const maxMessageLength = 200;

  /// One page of a list endpoint. [payload] is what [data] returned.
  static ApiPage<T> page<T>(
    Object? payload,
    T Function(Map<String, dynamic> json) item,
  ) {
    final json = payload! as Map<String, dynamic>;
    final items = (json['items'] as List<dynamic>? ?? const [])
        .map((e) => item(e as Map<String, dynamic>))
        .toList();
    return ApiPage(
      items,
      (json['totalCount'] as num?)?.toInt() ?? items.length,
    );
  }
}

/// A parsed page, ready for `PagingController.takePage`.
final class ApiPage<T> implements Paginated<T> {
  const ApiPage(this.result, this.total);

  @override
  final List<T> result;

  @override
  final int total;
}
