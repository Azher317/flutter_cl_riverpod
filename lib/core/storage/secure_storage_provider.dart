import 'package:app/core/network/clients_lib.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

part 'secure_storage_provider.g.dart';

/// The one secure store configuration. `main` uses it directly (before the
/// `ProviderScope` exists) for `FreshInstallGuard`.
///
/// Android uses the plugin's default store (AES-GCM, key wrapped by RSA-OAEP
/// in the Keystore). flutter_secure_storage 10 already wrote there: with
/// `migrateOnAlgorithmChange` on (its default) it ignored the old
/// `encryptedSharedPreferences: true` option, which 11 removed. So a session
/// saved by 10.x is still read by 11.x.
FlutterSecureStorage createSecureStorage() {
  const iosOptions = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock,
  );
  return const FlutterSecureStorage(iOptions: iosOptions);
}

// keepAlive: App-lifetime service: storage.
@Riverpod(keepAlive: true)
FlutterSecureStorage flutterSecureStorage(Ref ref) => createSecureStorage();

extension SecureStorageRefX on Ref {
  FlutterSecureStorage get secureStorage => read(flutterSecureStorageProvider);
}
