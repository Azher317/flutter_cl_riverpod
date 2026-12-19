// Rules for coming back to the app (lib/core/lifecycle/, run 6): only a
// return after 5 minutes or more in the background counts as a long
// absence; then loads older than their "stale after" (default 5 min)
// reload, permission states are read again and the app config is checked.
// A short trip away refreshes nothing.
import 'package:app/core/config/app_config_check.dart';
import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/lifecycle/resume_checks.dart';
import 'package:app/core/lifecycle/stale_after.dart';
import 'package:app/core/permissions/permission_service.dart';
import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Permissions implements PermissionService {
  int reads = 0;

  @override
  Future<AppPermissionStatus> status(AppPermission permission) async {
    reads++;
    return AppPermissionStatus.granted;
  }

  @override
  Future<AppPermissionStatus> request(AppPermission permission) =>
      throw UnimplementedError();

  @override
  Future<bool> shouldShowRationale(AppPermission permission) =>
      throw UnimplementedError();

  @override
  Future<bool> openSettings() => throw UnimplementedError();
}

class _Config implements AppConfigCheck {
  int checks = 0;

  @override
  Future<void> check() async => checks++;
}

void main() {
  // The time the app sees (`clock`), moved by the test.
  var now = DateTime(2026);
  Future<void> at(Future<void> Function() body) {
    now = DateTime(2026);
    return withClock(Clock(() => now), body);
  }

  /// Lets Riverpod run what it scheduled.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  /// Goes to the background for [away], then comes back.
  Future<void> leaveFor(AppLifecycle lifecycle, Duration away) async {
    lifecycle
      ..changed(AppLifecycleState.inactive)
      ..changed(AppLifecycleState.hidden)
      ..changed(AppLifecycleState.paused);
    now = now.add(away);
    lifecycle
      ..changed(AppLifecycleState.hidden)
      ..changed(AppLifecycleState.inactive)
      ..changed(AppLifecycleState.resumed);
    await settle();
  }

  test('a long absence is 5 minutes or more in the background', () {
    return at(() async {
      final lifecycle = AppLifecycle();
      var long = 0;
      var any = 0;
      lifecycle
        ..onLongResume(() => long++)
        ..onResume(() => any++);

      await leaveFor(lifecycle, const Duration(minutes: 4, seconds: 59));
      expect((any, long), (1, 0));

      await leaveFor(lifecycle, const Duration(minutes: 5));
      expect((any, long), (2, 1));
    });
  });

  test('a notification shade (inactive only) is not an absence', () {
    return at(() async {
      final lifecycle = AppLifecycle();
      var long = 0;
      lifecycle
        ..onLongResume(() => long++)
        ..changed(AppLifecycleState.inactive);
      now = now.add(const Duration(minutes: 10));
      lifecycle.changed(AppLifecycleState.resumed);
      expect(long, 0);
    });
  });

  group('refreshWhenStale', () {
    for (final (name, after, away, builds) in [
      (
        '6 min away, stale after 5 min: reloads',
        const Duration(minutes: 5),
        const Duration(minutes: 6),
        2,
      ),
      (
        '2 min away: nothing reloads',
        const Duration(minutes: 5),
        const Duration(minutes: 2),
        1,
      ),
      (
        '6 min away, stale after 30 min: keeps its load',
        const Duration(minutes: 30),
        const Duration(minutes: 6),
        1,
      ),
    ]) {
      test(name, () {
        return at(() async {
          var built = 0;
          final load = FutureProvider.autoDispose<int>((ref) async {
            ref.refreshWhenStale(after: after);
            return ++built;
          });
          final container = ProviderContainer.test()..listen(load, (_, _) {});
          await container.read(load.future);
          expect(built, 1);
          await leaveFor(container.read(appLifecycleProvider), away);
          await container.read(load.future);
          expect(built, builds);
        });
      });
    }
  });

  test('after a long absence permission states are read again and the app '
      'config is checked; after a short one, not', () {
    return at(() async {
      final permissions = _Permissions();
      final config = _Config();
      final camera = permissionStatusProvider(AppPermission.camera);
      final container =
          ProviderContainer.test(
              overrides: [
                permissionServiceProvider.overrideWithValue(permissions),
                appConfigCheckProvider.overrideWithValue(config),
              ],
            )
            ..listen(resumeChecksProvider, (_, _) {})
            ..listen(camera, (_, _) {});
      await container.read(camera.future);
      expect(permissions.reads, 1);
      final lifecycle = container.read(appLifecycleProvider);

      await leaveFor(lifecycle, const Duration(minutes: 1));
      await container.read(camera.future);
      expect((permissions.reads, config.checks), (1, 0));

      await leaveFor(lifecycle, const Duration(minutes: 5));
      await container.read(camera.future);
      expect((permissions.reads, config.checks), (2, 1));
    });
  });
}
