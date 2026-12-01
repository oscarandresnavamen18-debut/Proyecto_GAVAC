import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/voice/voice_dictation_directory.dart';
import 'package:gestion_ganadera/core/widgets/voice_dictation_button.dart';

void main() {
  group('VoiceDictationButton', () {
    testWidgets('actualiza el controlador cuando el dictado coincide con el campo', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: controller,
              decoration: InputDecoration(
                suffixIcon: VoiceDictationButton(
                  controller: controller,
                  fieldContext: VoiceFieldContext.chapeta,
                  captureHandler: (_, __, ___) async => 'chapeta ch 250',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      await tester.pumpAndSettle();

      expect(controller.text, 'CH-250');
    });

    testWidgets('no sobrescribe el controlador y muestra aviso si el dictado es invalido', (tester) async {
      final controller = TextEditingController(text: 'VACA');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: controller,
              decoration: InputDecoration(
                suffixIcon: VoiceDictationButton(
                  controller: controller,
                  fieldContext: VoiceFieldContext.tipoAnimal,
                  captureHandler: (_, __, ___) async => 'lluvia intensa en el norte',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      await tester.pumpAndSettle();

      expect(controller.text, 'VACA');
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });
}
