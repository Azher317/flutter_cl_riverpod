import 'package:app/core/errors/failures.dart';
import 'package:app/core/feedback/app_haptics.dart';
import 'package:app/core/messaging/failure_messenger.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/hooks/use_server_field_errors.dart';
import 'package:app/core/widgets/buttons/filled_loading_button.dart';
import 'package:app/core/widgets/form_body.dart';
import 'package:app/core/widgets/form_fields/password_form_field.dart';
import 'package:app/core/widgets/form_fields/phone_form_field.dart';
import 'package:app/core/widgets/layout/content_box.dart';
import 'package:app/features/auth/presentation/notifiers/login_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The sign-in form's fields, for the server's field errors.
enum _Field { phone, password }

/// The server's names for [_Field]s (LoginRequestModel's JSON keys).
const _serverFields = {
  'phoneNumber': _Field.phone,
  'password': _Field.password,
};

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
    final serverErrors = useServerFieldErrors({
      _Field.phone: phoneController,
      _Field.password: passwordController,
    });

    final loginState = ref.watch(loginProvider);
    final isLoading = loginState.isLoading;

    ref.listen<AsyncValue<void>>(loginProvider, (previous, next) {
      // On success, LoginNotifier hands the session to the core Session
      // notifier, and the router's redirect navigates to home — no imperative
      // navigation needed here. Password managers save the pair now.
      if (next is AsyncData && (previous?.isLoading ?? false)) {
        TextInput.finishAutofillContext();
      }
      if (next is AsyncError) {
        final error = next.error;
        if (error is Failure) {
          final onFields = context.showFailureOnFields(error, _serverFields);
          serverErrors.show(onFields);
          // Take the user to the first field the server flagged.
          if (onFields.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              formKey.submit();
            });
          }
        } else {
          AppMessenger.show(
            context.l10n.defaultErrorMessage,
            type: MessageType.error,
          );
        }
      }
    });

    void submit() {
      if (!formKey.submit()) {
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
        // Password managers fill and save the phone and password together.
        builder: (context, padding) => AutofillGroup(
          child: FormBody(
            // FormBody keeps the safe areas itself (its SafeArea), so the
            // bottom inset ContentBox adds is replaced here, not added.
            padding: padding.copyWith(
              top: Insets.medium,
              bottom: Insets.medium,
            ),
            centered: true,
            spacing: Insets.medium,
            formKey: formKey,
            children: [
              PhoneFormField(
                controller: phoneController,
                focusNode: phoneFocus,
                textInputAction: TextInputAction.next,
                errorText: serverErrors[_Field.phone],
                onCountryChanged: (code) => dialCode.value = code,
                onFieldSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(passwordFocus),
              ),
              PasswordFormField(
                controller: passwordController,
                validator: context.validator.minLength(6).build(),
                focusNode: passwordFocus,
                errorText: serverErrors[_Field.password],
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
      ),
    );
  }
}
