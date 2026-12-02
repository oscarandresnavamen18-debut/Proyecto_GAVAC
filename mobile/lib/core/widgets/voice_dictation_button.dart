import 'package:material_ui/material_ui.dart';

import '../theme/gavac_colors.dart';
import '../voice/voice_dictation_directory.dart';
import 'gavac_form_dialog.dart';

typedef VoiceCaptureHandler = Future<String?> Function(
  BuildContext context,
  VoiceFieldContext fieldContext,
  List<String> allowedValues,
);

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
      builder: (dialogContext) => GavacFormDialog(
        title: 'Dictado por voz (directorio interno)',
        icon: Icons.mic_rounded,
        iconBgColor: GavacColors.successBg,
        scrollable: false,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habla o ingresa el texto dictado segun el campo actual:',
              style: gavacFieldTextStyle(),
            ),
            if (hints.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Ejemplos validos: ${hints.join(', ')}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: GavacColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: input,
              autofocus: true,
              style: gavacFieldTextStyle(),
              decoration: gavacFormDecoration(
                'Texto dictado',
                hintText: 'Ej. CH 250 o vaca',
                prefixIcon: Icons.mic_rounded,
              ),
              onSubmitted: (val) => Navigator.pop(dialogContext, val),
            ),
          ],
        ),
        actions: gavacDialogActions(
          context: dialogContext,
          confirmLabel: 'Aplicar',
          confirmIcon: Icons.check_rounded,
          onConfirm: () => Navigator.pop(dialogContext, input.text),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: const Icon(
        Icons.mic_rounded,
        color: GavacFormDialogTokens.primary,
      ),
      onPressed: () => _handleTap(context),
    );
  }
}
