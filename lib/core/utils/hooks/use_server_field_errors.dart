import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// The server's messages under a form's fields (a 422's field errors, from
/// `context.showFailureOnFields`). Each one stays until its field's text
/// changes.
///
/// ```dart
/// final serverErrors = useServerFieldErrors({_Field.phone: phoneController});
/// PhoneFormField(controller: phoneController, errorText: serverErrors[_Field.phone]);
/// // on failure:
/// serverErrors.show(context.showFailureOnFields(failure, {'phoneNumber': _Field.phone}));
/// ```
ServerFieldErrors<F> useServerFieldErrors<F>(
  Map<F, TextEditingController> fields,
) {
  final errors = useState<Map<F, String>>(const {});
  // Each field's text when its message came: a change from it clears it.
  final textAtShow = useRef(<F, String>{});

  useEffect(() {
    final listeners = <F, VoidCallback>{};
    for (final MapEntry(key: field, value: controller) in fields.entries) {
      void listener() {
        if (!errors.value.containsKey(field)) return;
        if (controller.text == textAtShow.value[field]) return;
        errors.value = {...errors.value}..remove(field);
      }

      controller.addListener(listener);
      listeners[field] = listener;
    }
    return () {
      for (final MapEntry(key: field, value: listener) in listeners.entries) {
        fields[field]?.removeListener(listener);
      }
    };
  }, [...fields.keys, ...fields.values]);

  return ServerFieldErrors._(errors, textAtShow, fields);
}

class ServerFieldErrors<F> {
  ServerFieldErrors._(this._errors, this._textAtShow, this._fields);

  final ValueNotifier<Map<F, String>> _errors;
  final ObjectRef<Map<F, String>> _textAtShow;
  final Map<F, TextEditingController> _fields;

  /// The server's message for [field], or null.
  String? operator [](F field) => _errors.value[field];

  bool get isEmpty => _errors.value.isEmpty;

  /// Shows [errors] under their fields, replacing earlier ones.
  void show(Map<F, String> errors) {
    _textAtShow.value = {
      for (final field in errors.keys) field: _fields[field]?.text ?? '',
    };
    _errors.value = Map.unmodifiable(errors);
  }
}
