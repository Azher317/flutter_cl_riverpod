// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'read_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [ReadCache]: the signed-in user's space, read at each call.
// keepAlive: App-lifetime service: storage.

@ProviderFor(readCache)
final readCacheProvider = ReadCacheProvider._();

/// The app's [ReadCache]: the signed-in user's space, read at each call.
// keepAlive: App-lifetime service: storage.

final class ReadCacheProvider
    extends $FunctionalProvider<ReadCache, ReadCache, ReadCache>
    with $Provider<ReadCache> {
  /// The app's [ReadCache]: the signed-in user's space, read at each call.
  // keepAlive: App-lifetime service: storage.
  ReadCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readCacheHash();

  @$internal
  @override
  $ProviderElement<ReadCache> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReadCache create(Ref ref) {
    return readCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReadCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReadCache>(value),
    );
  }
}

String _$readCacheHash() => r'1be1da7deb4cc345a6e8f0626ab4c5ace786f5ab';
