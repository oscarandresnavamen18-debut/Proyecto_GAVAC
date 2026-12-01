import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/voice/voice_dictation_directory.dart';

void main() {
  group('VoiceDictationDirectory', () {
    test('normaliza chapetas dictadas con CH y numeros en palabras', () {
      final r1 = VoiceDictationDirectory.parse(
        'chapeta CH 250',
        context: VoiceFieldContext.chapeta,
      );
      expect(r1.matched, isTrue);
      expect(r1.normalizedValue, 'CH-250');

      final r2 = VoiceDictationDirectory.parse(
        'che doscientos cincuenta',
        context: VoiceFieldContext.chapeta,
      );
      expect(r2.matched, isTrue);
      expect(r2.normalizedValue, 'CH-250');
    });

    test('reconoce tipo de animal y rechaza texto fuera de dominio', () {
      final ok = VoiceDictationDirectory.parse(
        'es una vaca',
        context: VoiceFieldContext.tipoAnimal,
      );
      expect(ok.matched, isTrue);
      expect(ok.normalizedValue, 'VACA');

      final invalid = VoiceDictationDirectory.parse(
        'lluvia intensa en el norte',
        context: VoiceFieldContext.tipoAnimal,
      );
      expect(invalid.matched, isFalse);
    });

    test('parsea numeros en letras o digitos para litros y precios', () {
      final litros = VoiceDictationDirectory.parse(
        'doce punto cinco litros',
        context: VoiceFieldContext.litros,
      );
      expect(litros.matched, isTrue);
      expect(litros.normalizedValue, '12.5');

      final precio = VoiceDictationDirectory.parse(
        'dos mil quinientos',
        context: VoiceFieldContext.precio,
      );
      expect(precio.matched, isTrue);
      expect(precio.normalizedValue, '2500');
    });

    test('normaliza diagnosticos y vacunas del catalogo sanitario', () {
      final mastitis = VoiceDictationDirectory.parse(
        'diagnostico mastitis aguda',
        context: VoiceFieldContext.causa,
      );
      expect(mastitis.matched, isTrue);
      expect(mastitis.normalizedValue, 'MASTITIS');

      final aftosa = VoiceDictationDirectory.parse(
        'vacuna fiebre aftosa',
        context: VoiceFieldContext.causa,
      );
      expect(aftosa.matched, isTrue);
      expect(aftosa.normalizedValue, 'AFTOSA');

      expect(VoiceDictationDirectory.catalogSuggestions(VoiceFieldContext.causa), isNotEmpty);
    });
  });
}
