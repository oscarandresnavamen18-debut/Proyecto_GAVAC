enum VoiceFieldContext {
  chapeta,
  tipoAnimal,
  potrero,
  insumo,
  litros,
  precio,
  causa,
  eventoReproductivo,
  textoLibre,
}

class VoiceParseResult {
  const VoiceParseResult({
    required this.matched,
    required this.normalizedValue,
    this.reason,
  });

  final bool matched;
  final String normalizedValue;
  final String? reason;
}

/// Directorio interno de reglas, sinonimos y normalizacion por campo para dictado.
class VoiceDictationDirectory {
  const VoiceDictationDirectory._();

  static const Set<String> _fillerWords = {
    'el', 'la', 'los', 'las', 'un', 'una', 'unos', 'unas',
    'por', 'favor', 'pon', 'poner', 'escribe', 'escribir', 'anota', 'anotar',
    'campo', 'de', 'del', 'en', 'con', 'numero', 'nro', 'espacio', 'guion',
  };

  static const Map<String, int> _units = {
    'cero': 0,
    'uno': 1,
    'una': 1,
    'un': 1,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'seis': 6,
    'siete': 7,
    'ocho': 8,
    'nueve': 9,
    'diez': 10,
    'once': 11,
    'doce': 12,
    'trece': 13,
    'catorce': 14,
    'quince': 15,
    'dieciseis': 16,
    'diecisiete': 17,
    'dieciocho': 18,
    'diecinueve': 19,
    'veinte': 20,
    'veintiuno': 21,
    'veintidos': 22,
    'veintitres': 23,
    'veinticuatro': 24,
    'veinticinco': 25,
    'veintiseis': 26,
    'veintisiete': 27,
    'veintiocho': 28,
    'veintinueve': 29,
  };

  static const Map<String, int> _tens = {
    'treinta': 30,
    'cuarenta': 40,
    'cincuenta': 50,
    'sesenta': 60,
    'setenta': 70,
    'ochenta': 80,
    'noventa': 90,
  };

  static const Map<String, int> _hundreds = {
    'cien': 100,
    'ciento': 100,
    'doscientos': 200,
    'doscientas': 200,
    'trescientos': 300,
    'trescientas': 300,
    'cuatrocientos': 400,
    'cuatrocientas': 400,
    'quinientos': 500,
    'quinientas': 500,
    'seiscientos': 600,
    'seiscientas': 600,
    'setecientos': 700,
    'setecientas': 700,
    'ochocientos': 800,
    'ochocientas': 800,
    'novecientos': 900,
    'novecientas': 900,
  };

  static const Map<String, String> _animalCatalog = {
    'vaca': 'VACA',
    'vacas': 'VACA',
    'novilla': 'NOVILLA',
    'novillas': 'NOVILLA',
    'toro': 'TORO',
    'toros': 'TORO',
    'ternera': 'TERNERA',
    'terneras': 'TERNERA',
    'ternero': 'TERNERO',
    'terneros': 'TERNERO',
  };

  static const Map<String, String> _reproCatalog = {
    'celo': 'CELO',
    'calor': 'CELO',
    'inseminacion': 'INSEMINACION',
    'inseminar': 'INSEMINACION',
    'prenez': 'PRENEZ',
    'prenada': 'PRENEZ',
    'parto': 'PARTO',
    'pario': 'PARTO',
  };

  static const Map<String, String> _healthCatalog = {
    'mastitis': 'MASTITIS',
    'aftosa': 'AFTOSA',
    'fiebre aftosa': 'AFTOSA',
    'parasitosis': 'PARASITOSIS',
    'parasitos': 'PARASITOSIS',
    'brucelosis': 'BRUCELOSIS',
    'cojera': 'COJERA',
    'cojo': 'COJERA',
  };

  static String _stripAccentsAndNormalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9\s\.,-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<String> catalogSuggestions(VoiceFieldContext context) {
    switch (context) {
      case VoiceFieldContext.chapeta:
        return const ['CH 250', 'CH-101'];
      case VoiceFieldContext.tipoAnimal:
        return const ['VACA', 'NOVILLA', 'TORO', 'TERNERA', 'TERNERO'];
      case VoiceFieldContext.eventoReproductivo:
        return const ['CELO', 'INSEMINACION', 'PRENEZ', 'PARTO'];
      case VoiceFieldContext.causa:
        return const ['MASTITIS', 'AFTOSA', 'PARASITOSIS', 'BRUCELOSIS', 'COJERA'];
      case VoiceFieldContext.potrero:
      case VoiceFieldContext.insumo:
      case VoiceFieldContext.litros:
      case VoiceFieldContext.precio:
      case VoiceFieldContext.textoLibre:
        return const [];
    }
  }

  static VoiceParseResult parse(
    String rawSpoken, {
    required VoiceFieldContext context,
    List<String> allowedValues = const [],
  }) {
    final clean = _stripAccentsAndNormalize(rawSpoken);
    if (clean.isEmpty) {
      return const VoiceParseResult(
        matched: false,
        normalizedValue: '',
        reason: 'No se detecto dictado util para este campo.',
      );
    }

    switch (context) {
      case VoiceFieldContext.chapeta:
        return _parseChapeta(clean);
      case VoiceFieldContext.tipoAnimal:
        return _parseCatalog(
          clean,
          _animalCatalog,
          allowedValues: allowedValues,
          expectedHint: 'Diga un tipo valido: vaca, novilla, toro, ternera o ternero.',
        );
      case VoiceFieldContext.eventoReproductivo:
        return _parseCatalog(
          clean,
          _reproCatalog,
          allowedValues: allowedValues,
          expectedHint: 'Diga un evento valido: celo, inseminacion, prenez o parto.',
        );
      case VoiceFieldContext.causa:
        final mappedHealth = _parseCatalog(
          clean,
          _healthCatalog,
          allowedValues: allowedValues,
          expectedHint: 'Diga un diagnostico o vacuna valida, o detalle el motivo.',
        );
        if (mappedHealth.matched) return mappedHealth;
        return _parseCatalogOrPhrase(clean, allowedValues: allowedValues);
      case VoiceFieldContext.litros:
      case VoiceFieldContext.precio:
        return _parseNumber(clean, allowDecimal: true, allowZero: false);
      case VoiceFieldContext.potrero:
      case VoiceFieldContext.insumo:
        return _parseCatalogOrPhrase(clean, allowedValues: allowedValues);
      case VoiceFieldContext.textoLibre:
        final words = clean
            .split(' ')
            .where((w) => w.isNotEmpty && !_fillerWords.contains(w))
            .toList();
        final text = (words.isEmpty ? clean : words.join(' ')).trim();
        return VoiceParseResult(matched: text.isNotEmpty, normalizedValue: text);
    }
  }

  static VoiceParseResult _parseChapeta(String clean) {
    final tokens = clean
        .split(RegExp(r'[\s-]+'))
        .where((t) => t.isNotEmpty && !_fillerWords.contains(t))
        .toList();

    String? prefix;
    final numberParts = <String>[];

    for (var i = 0; i < tokens.length; i++) {
      final tok = tokens[i];
      if (tok == 'chapeta' || tok == 'ch' || tok == 'che') {
        prefix ??= 'CH';
        continue;
      }
      if (RegExp(r'^[a-z]{1,3}$').hasMatch(tok) &&
          !_units.containsKey(tok) &&
          !_tens.containsKey(tok) &&
          !_hundreds.containsKey(tok) &&
          tok != 'mil') {
        prefix ??= tok.toUpperCase();
        continue;
      }
      numberParts.add(tok);
    }

    final digits = _extractNumberTokenString(numberParts.join(' '));
    if (digits == null || digits.isEmpty) {
      return const VoiceParseResult(
        matched: false,
        normalizedValue: '',
        reason: 'Chapeta no reconocida. Ejemplo: "CH 250" o "chapeta doscientos cincuenta".',
      );
    }

    final resolvedPrefix = prefix ?? 'CH';
    return VoiceParseResult(
      matched: true,
      normalizedValue: '$resolvedPrefix-$digits',
    );
  }

  static VoiceParseResult _parseCatalog(
    String clean,
    Map<String, String> synonyms, {
    required List<String> allowedValues,
    required String expectedHint,
  }) {
    final tokens = clean
        .split(' ')
        .where((w) => w.isNotEmpty && !_fillerWords.contains(w))
        .toList();

    for (final tok in tokens) {
      final mapped = synonyms[tok];
      if (mapped != null) {
        if (allowedValues.isNotEmpty) {
          final match = allowedValues.cast<String?>().firstWhere(
            (v) => v?.toLowerCase() == mapped.toLowerCase(),
            orElse: () => null,
          );
          if (match == null) {
            return VoiceParseResult(
              matched: false,
              normalizedValue: '',
              reason: '$mapped no esta disponible en este formulario.',
            );
          }
          return VoiceParseResult(matched: true, normalizedValue: match);
        }
        return VoiceParseResult(matched: true, normalizedValue: mapped);
      }
    }

    if (allowedValues.isNotEmpty) {
      final candidate = tokens.join(' ').toLowerCase();
      for (final opt in allowedValues) {
        if (_stripAccentsAndNormalize(opt) == candidate) {
          return VoiceParseResult(matched: true, normalizedValue: opt);
        }
      }
    }

    return VoiceParseResult(
      matched: false,
      normalizedValue: '',
      reason: expectedHint,
    );
  }

  static VoiceParseResult _parseCatalogOrPhrase(
    String clean, {
    required List<String> allowedValues,
  }) {
    final tokens = clean
        .split(' ')
        .where((w) => w.isNotEmpty && !_fillerWords.contains(w))
        .toList();
    final phrase = (tokens.isEmpty ? clean : tokens.join(' ')).trim();
    if (phrase.isEmpty) {
      return const VoiceParseResult(
        matched: false,
        normalizedValue: '',
        reason: 'No se detecto un valor valido.',
      );
    }

    if (allowedValues.isNotEmpty) {
      final normPhrase = _stripAccentsAndNormalize(phrase);
      for (final opt in allowedValues) {
        if (_stripAccentsAndNormalize(opt) == normPhrase) {
          return VoiceParseResult(matched: true, normalizedValue: opt);
        }
      }
      for (final opt in allowedValues) {
        final normOpt = _stripAccentsAndNormalize(opt);
        if (normOpt.contains(normPhrase) || normPhrase.contains(normOpt)) {
          return VoiceParseResult(matched: true, normalizedValue: opt);
        }
      }
      return const VoiceParseResult(
        matched: false,
        normalizedValue: '',
        reason: 'El dictado no coincide con las opciones disponibles.',
      );
    }

    return VoiceParseResult(matched: true, normalizedValue: phrase);
  }

  static VoiceParseResult _parseNumber(
    String clean, {
    required bool allowDecimal,
    required bool allowZero,
  }) {
    final normalizedSeparators = clean.replaceAll(',', '.');
    final direct = double.tryParse(normalizedSeparators);
    if (direct != null) {
      if (!allowZero && direct <= 0) {
        return const VoiceParseResult(
          matched: false,
          normalizedValue: '',
          reason: 'El valor numerico debe ser mayor que cero.',
        );
      }
      final formatted = direct == direct.roundToDouble()
          ? direct.toInt().toString()
          : direct.toString();
      return VoiceParseResult(matched: true, normalizedValue: formatted);
    }

    final tokens = normalizedSeparators
        .split(' ')
        .where((w) => w.isNotEmpty && !_fillerWords.contains(w))
        .toList();
    final parsedNum = _wordsToNumber(tokens);
    if (parsedNum == null || (!allowZero && parsedNum <= 0)) {
      return const VoiceParseResult(
        matched: false,
        normalizedValue: '',
        reason: 'No se detecto una cantidad valida.',
      );
    }
    final formatted = parsedNum == parsedNum.roundToDouble()
        ? parsedNum.toInt().toString()
        : parsedNum.toString();
    return VoiceParseResult(matched: true, normalizedValue: formatted);
  }

  static String? _extractNumberTokenString(String text) {
    final directDigits = RegExp(r'\d+').firstMatch(text)?.group(0);
    if (directDigits != null) return directDigits;

    final tokens = text
        .split(' ')
        .where((w) => w.isNotEmpty && !_fillerWords.contains(w))
        .toList();
    final numVal = _wordsToNumber(tokens);
    if (numVal == null) return null;
    return numVal.round().toString();
  }

  static double? _wordsToNumber(List<String> tokens) {
    if (tokens.isEmpty) return null;
    var total = 0.0;
    var current = 0.0;
    var foundAny = false;

    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (t == 'y') continue;

      if (t == 'punto' || t == 'coma' || t == 'con') {
        if (!foundAny) continue;
        final decTokens = tokens.sublist(i + 1);
        final decStr = _decimalsFromTokens(decTokens);
        if (decStr.isNotEmpty) {
          return (total + current) + double.parse('0.$decStr');
        }
        break;
      }

      final asNum = double.tryParse(t);
      if (asNum != null) {
        current += asNum;
        foundAny = true;
        continue;
      }

      if (_hundreds.containsKey(t)) {
        current += _hundreds[t]!;
        foundAny = true;
        continue;
      }

      if (_tens.containsKey(t)) {
        current += _tens[t]!;
        foundAny = true;
        continue;
      }

      if (_units.containsKey(t)) {
        current += _units[t]!;
        foundAny = true;
        continue;
      }

      if (t == 'mil') {
        final base = current == 0 ? 1.0 : current;
        total += base * 1000.0;
        current = 0.0;
        foundAny = true;
        continue;
      }
    }

    if (!foundAny) return null;
    return total + current;
  }

  static String _decimalsFromTokens(List<String> tokens) {
    final buf = StringBuffer();
    for (final t in tokens) {
      if (RegExp(r'^\d+$').hasMatch(t)) {
        buf.write(t);
      } else if (_units.containsKey(t)) {
        buf.write(_units[t]!);
      }
    }
    return buf.toString();
  }
}
