import 'package:app/core/permissions/permission_service.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/storage/storage_keys.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'permission_ask_log.g.dart';

/// Which permissions this app has already shown the system prompt for,
/// kept across launches. Android can't tell "never asked" from "don't ask
/// again" before a request (both read as denied, no rationale); with this,
/// `ensurePermission` offers Settings instead of a prompt Android would
/// silently skip.
class PermissionAskLog {
  PermissionAskLog(this._prefs);

  final SharedPreferences _prefs;

  static String _key(AppPermission p) =>
      '${PreferenceKeys.permissionAsked}.${p.name}';

  bool wasAsked(AppPermission permission) =>
      _prefs.getBool(_key(permission)) ?? false;

  Future<void> markAsked(AppPermission permission) =>
      _prefs.setBool(_key(permission), true);
}

// keepAlive: App-lifetime service: permissions.
@Riverpod(keepAlive: true)
PermissionAskLog permissionAskLog(Ref ref) =>
    PermissionAskLog(ref.sharedPreferences);
