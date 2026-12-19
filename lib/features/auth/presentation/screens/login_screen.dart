import 'package:app/core/errors/failures.dart';
import 'package:app/core/feedback/app_haptics.dart';
import 'package:app/core/messaging/failure_messenger.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/buttons/filled_loading_button.dart';
import 'package:app/core/widgets/form_body.dart';
import 'package:app/core/widgets/form_fields/password_form_field.dart';
import 'package:app/core/widgets/form_fields/phone_form_field.dart';
import 'package:app/core/widgets/layout/content_box.dart';
import 'package:app/features/auth/presentation/notifiers/login_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class LoginScreen extends StatefulHookConsumerWidget {
  const LoginScreen({super.key, this.reason});

  /// Why sign-in opened (`RouteNames.reasonExpired` /
  /// `RouteNames.reasonUnreadable`, the route's `reason` query): said once,
  /// in a snackbar, when the screen appears.
  final String? reason;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l10n = context.l10n;
      final text = switch (widget.reason) {
        RouteNames.reasonExpired => l10n.sessionExpired,
        RouteNames.reasonUnreadable => l10n.sessionUnreadable,
        _ => null,
      };
      AppMessenger.show(text, type: MessageType.warning);
    });
  }

  @override
  Widget build(BuildContext context) {
    final formKey = useMemoized(GlobalKey<FormState>.new);

    final phoneController = useTextEditingController();
    final passwordController = useTextEditingController();

    final phoneFocus = useFocusNode();
    final passwordFocus = useFocusNode();
    // International phone format only (AppConfig.phoneFormat).
    final dialCode = useRef(PhoneFormField.initialDialCode);

    final loginState = ref.watch(loginProvider);
    final isLoading = loginState.isLoading;

    ref.listen<AsyncValue<void>>(loginProvider, (previous, next) {
      // On success, LoginNotifier hands the session to the core Session
      // notifier, and the router's redirect navigates to home — no imperative
      // navigation needed here.
      if (next is AsyncError) {
        final error = next.error;
        if (error is Failure) {
          context.showFailure(error);
        } else {
          AppMessenger.show(
            context.l10n.defaultErrorMessage,
            type: MessageType.error,
          );
        }
      }
    });

    void submit() {
      if (formKey.isNotValid()) {
        AppHaptics.error();
        return;
      }
      ref
          .read(loginProvider.notifier)
          .login(
            phone: PhoneFormField.valueOf(
              phoneController.text,
              dialCode: dialCode.value,
            ),
            password: passwordController.text,
          );
    }

    return Scaffold(
      body: ContentBox(
        maxWidth: Layout.singleColumnMaxWidth,
        builder: (context, padding) => FormBody(
          padding: padding.copyWith(top: Insets.medium, bottom: Insets.medium),
          centered: true,
          spacing: Insets.medium,
          formKey: formKey,
          children: [
            PhoneFormField(
              controller: phoneController,
              focusNode: phoneFocus,
              textInputAction: TextInputAction.next,
              onCountryChanged: (code) => dialCode.value = code,
              onFieldSubmitted: (_) =>
                  FocusScope.of(context).requestFocus(passwordFocus),
            ),
            PasswordFormField(
              controller: passwordController,
              validator: context.validator.minLength(6).build(),
              focusNode: passwordFocus,
              onFieldSubmitted: (value) => submit(),
            ),
            const SizedBox(height: 56),
            FilledLoadingButton(
              onPressed: submit,
              isLoading: isLoading,
              child: Text(context.l10n.login),
            ),
          ],
        ),
      ),
    );
  }
}
