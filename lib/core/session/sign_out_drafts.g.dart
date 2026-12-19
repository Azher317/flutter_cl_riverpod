// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_out_drafts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(signOutDrafts)
final signOutDraftsProvider = SignOutDraftsProvider._();

final class SignOutDraftsProvider
    extends $FunctionalProvider<SignOutDrafts, SignOutDrafts, SignOutDrafts>
    with $Provider<SignOutDrafts> {
  SignOutDraftsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signOutDraftsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signOutDraftsHash();

  @$internal
  @override
  $ProviderElement<SignOutDrafts> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SignOutDrafts create(Ref ref) {
    return signOutDrafts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SignOutDrafts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SignOutDrafts>(value),
    );
  }
}

String _$signOutDraftsHash() => r'a84f83fdbd34e355c3a4c135d844c0c6b035d647';
