import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/form_body.dart';
import 'package:app/core/widgets/form_fields/custom_text_form_field.dart';
import 'package:app/core/widgets/form_fields/image_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper/image_cropper.dart';

import '../../helpers/pump_app.dart';

/// Sending a form with a wrong field takes the user to it: the first wrong
/// field scrolls into view, gets focus, and its error is read to screen
/// readers (decided 2026-12-19).
void main() {
  final formKey = GlobalKey<FormState>();

  /// Ten fields down a phone-sized screen; [empty] ones fail "required".
  Future<List<TextEditingController>> pumpLongForm(
    WidgetTester tester, {
    required Set<int> empty,
  }) async {
    final controllers = [
      for (var i = 0; i < 10; i++)
        TextEditingController(text: empty.contains(i) ? '' : 'filled'),
    ];
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(supportsAnnounce: true),
          child: FormBody(
            formKey: formKey,
            children: [
              for (var i = 0; i < 10; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 120),
                  child: CustomTextFormField(
                    controller: controllers[i],
                    hintText: 'field $i',
                    validator: (v) =>
                        (v ?? '').isEmpty ? 'fill field $i' : null,
                  ),
                ),
            ],
          ),
        ),
      ),
      size: const Size(390, 844),
    );
    return controllers;
  }

  /// What the app asks the platform to announce.
  List<String> recordAnnouncements(WidgetTester tester) {
    final said = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          said.add(
            (map['data']! as Map<Object?, Object?>)['message']! as String,
          );
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    return said;
  }

  bool onScreen(WidgetTester tester, Finder finder) {
    final rect = tester.getRect(finder);
    return rect.top >= 0 && rect.bottom <= 844;
  }

  bool focused(WidgetTester tester, String hint) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.widgetWithText(TextField, hint),
          matching: find.byType(EditableText),
        ),
      )
      .focusNode
      .hasFocus;

  testWidgets('the first wrong field, below the fold, scrolls into view, '
      'is focused and its error is announced', (tester) async {
    await pumpLongForm(tester, empty: {6, 8});
    final said = recordAnnouncements(tester);
    final field6 = find.widgetWithText(TextField, 'field 6');
    expect(onScreen(tester, field6), isFalse);

    expect(formKey.submit(), isFalse);
    await tester.pumpAndSettle();

    expect(onScreen(tester, field6), isTrue);
    expect(focused(tester, 'field 6'), isTrue);
    expect(focused(tester, 'field 8'), isFalse);
    expect(said, ['fill field 6']);
  });

  testWidgets('a wrong field that takes no focus (an image) still scrolls '
      'into view', (tester) async {
    final image = ValueNotifier<CroppedFile?>(null);
    await pumpApp(
      tester,
      FormBody(
        formKey: formKey,
        children: [
          const SizedBox(height: 1500),
          ImageFormField.notifier(
            image,
            height: 80,
            width: 300,
            imgheight: 40,
            hintText: 'photo',
          ),
        ],
      ),
      size: const Size(390, 844),
    );
    expect(onScreen(tester, find.text('photo')), isFalse);

    expect(formKey.submit(), isFalse);
    await tester.pumpAndSettle();

    expect(onScreen(tester, find.text('photo')), isTrue);
  });

  testWidgets('a valid form: submit is true and nothing moves', (tester) async {
    await pumpLongForm(tester, empty: {});
    expect(formKey.submit(), isTrue);
    await tester.pumpAndSettle();
    expect(onScreen(tester, find.widgetWithText(TextField, 'field 0')), isTrue);
    expect(focused(tester, 'field 0'), isFalse);
  });
}
