import 'package:material_ui/material_ui.dart';

import '../voice/voice_dictation_directory.dart';

typedef VoiceCaptureHandler = Future<String?> Function(
  BuildContext context,
  VoiceFieldContext fieldContext,
  List<String> allowedValues,
);

/// Boton de dictado guiado por directorio interno para formularios.
class VoiceDictationButton extends StatelessWidget {
  const VoiceDictationButton({
    super.key,
    required this.controller,
    required this.fieldContext,
    this.allowedValues = const [],
    this.onCaptured,
    this.captureHandler,
    this.tooltip = 'Dictar con directorio interno',
  });

  final TextEditingController controller;
  final VoiceFieldContext fieldContext;
  final List<String> allowedValues;
  final ValueChanged<String>? onCaptured;
  final VoiceCaptureHandler? captureHandler;
  final String tooltip;

  Future<void> _handleTap(BuildContext context) async {
    final spoken = captureHandler != null
        ? await captureHandler!(context, fieldContext, allowedValues)
        : await _showDictationDialog(context);
    if (spoken == null || !context.mounted) return;

    final parsed = VoiceDictationDirectory.parse(
      spoken,
      context: fieldContext,
      allowedValues: allowedValues,
    );

    if (!parsed.matched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            parsed.reason ?? 'El dictado no corresponde a este campo.',
          ),
        ),
      );
      return;
    }

    controller.text = parsed.normalizedValue;
    onCaptured?.call(parsed.normalizedValue);
  }

  Future<String?> _showDictationDialog(BuildContext context) {
    final input = TextEditingController();
    final hints = VoiceDictationDirectory.catalogSuggestions(fieldContext);
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dictado por voz (directorio interno)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Habla o ingresa el texto dictado segun el campo actual:',
              style: TextStyle(fontSize: 13),
            ),
            if (hints.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Ejemplos validos: ${hints.join(', ')}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: input,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Ej. CH 250 o vaca',
              ),
              onSubmitted: (val) => Navigator.pop(dialogContext, val),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, input.text),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: const Icon(Icons.mic_none_rounded),
      onPressed: () => _handleTap(context),
    );
  }
}
