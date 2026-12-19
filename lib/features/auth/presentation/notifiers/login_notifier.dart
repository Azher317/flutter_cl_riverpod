import 'package:app/core/network/ref_cancel.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/features/auth/di/auth_providers.dart';
import 'package:app/features/auth/domain/params/login_params.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'login_notifier.g.dart';

@riverpod
class LoginNotifier extends _$LoginNotifier {
  @override
  FutureOr<void> build() {}

  Future<void> login({required String phone, required String password}) async {
    // One sign-in at a time: a second tap, or the keyboard's "done" while
    // one is running, sends nothing.
    if (state.isLoading) return;
    state = const AsyncLoading();

    // Leaving the screen cancels the request (silently, CancelledFailure).
    // A sign-in is an action the user started: it is never retried by itself.
    final result = await ref
        .read(loginUseCaseProvider)
        .call(
          LoginParams(phone: phone, password: password),
          cancelToken: ref.cancelToken(),
        );
    if (!ref.mounted) return;

    state = result.fold((failure) => AsyncError(failure, StackTrace.current), (
      session,
    ) {
      ref.read(sessionProvider.notifier).setSession(session);
      return const AsyncData(null);
    });
  }
}
