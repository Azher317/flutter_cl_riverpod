/// Keys for the encrypted, Keychain/Keystore-backed secure store
/// (`flutterSecureStorageProvider`). Sensitive data (tokens/session) only.
abstract class SecureStorageKeys {
  const SecureStorageKeys._();

  static const String authSession = 'authentication';
}

/// Keys for plain, unencrypted `SharedPreferences`
/// (`sharedPreferencesProvider`). Non-sensitive data only — never tokens.
abstract class PreferenceKeys {
  const PreferenceKeys._();

  static const String settings = 'settings';

  /// Written on the first launch after an install (`FreshInstallGuard`).
  /// A reinstall wipes it; the iOS Keychain does not.
  static const String installMarker = 'install_marker';

  /// Set while a session is stored in the secure store (no token, only
  /// "there is one"): a slow Keychain at launch then never opens a signed-in
  /// user as signed out (`SessionRepository.hasStoredSession`).
  static const String sessionStored = 'session_stored';

  /// Prefix for "the system prompt was shown for this permission"
  /// (`PermissionAskLog`): how Android's "don't ask again" is recognised.
  static const String permissionAsked = 'permission_asked';
}
