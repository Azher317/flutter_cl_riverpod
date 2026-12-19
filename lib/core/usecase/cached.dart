/// A read's answer, and whether it came from the device's cache.
///
/// A repository method that keeps its last good answer (`cachedRead`,
/// lib/core/storage/read_cache.dart) returns `Either<Failure, Cached<T>>`:
/// [savedAt] is `null` for a fresh answer from the server, or the time the
/// cached copy was saved when the server could not be reached. `AppAsyncView`
/// then shows the data with "updated X ago" instead of an error.
///
/// Pure Dart, so the domain can name it (CLAUDE.md rule 4).
final class Cached<T> {
  const Cached(this.data, {this.savedAt});

  final T data;

  /// When the copy shown was saved; `null` when it is fresh.
  final DateTime? savedAt;

  bool get fromCache => savedAt != null;

  /// The same answer with its data changed (a model to an entity).
  Cached<R> map<R>(R Function(T data) convert) =>
      Cached(convert(data), savedAt: savedAt);

  @override
  bool operator ==(Object other) =>
      other is Cached<T> && other.data == data && other.savedAt == savedAt;

  @override
  int get hashCode => Object.hash(data, savedAt);
}
