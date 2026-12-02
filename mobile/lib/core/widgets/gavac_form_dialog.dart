import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/gavac_colors.dart';

class GavacFormDialogTokens {
  static const Color primary = GavacColors.primary;
  static const Color accent = GavacColors.accent;
  static const Color surface = GavacColors.surface;
  static const Color fieldFill = Color(0xFFE2E8F0);
  static const Color fieldBorder = Color(0xFF94A3B8);
  static const Color textPrimary = GavacColors.textPrimary;
  static const Color labelColor = GavacColors.textSecondary;
  static const Color hintColor = GavacColors.textMuted;
}

class GavacFormDialog extends StatelessWidget {
  const GavacFormDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.iconBgColor,
    required this.content,
    required this.actions,
    this.maxWidth = 520,
    this.onClose,
    this.scrollable = true,
  });

  final String title;
  final IconData icon;
  final Color iconBgColor;
  final Widget content;
  final List<Widget> actions;
  final double maxWidth;
  final VoidCallback? onClose;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final isolatedTheme = baseTheme.copyWith(
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: GavacFormDialogTokens.primary,
        onPrimary: Colors.white,
        secondary: GavacFormDialogTokens.accent,
        onSecondary: Colors.white,
        surface: GavacFormDialogTokens.surface,
        onSurface: GavacFormDialogTokens.textPrimary,
        error: GavacColors.dangerText,
        onError: Colors.white,
      ),
      canvasColor: GavacFormDialogTokens.surface,
      dialogTheme: const DialogThemeData(
        backgroundColor: GavacFormDialogTokens.surface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: GavacFormDialogTokens.fieldFill,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: GoogleFonts.plusJakartaSans(
          color: GavacFormDialogTokens.labelColor,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        floatingLabelStyle: GoogleFonts.plusJakartaSans(
          color: GavacFormDialogTokens.primary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: GoogleFonts.plusJakartaSans(
          color: GavacFormDialogTokens.hintColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: GavacFormDialogTokens.fieldBorder,
            width: 1.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: GavacFormDialogTokens.fieldBorder,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: GavacFormDialogTokens.primary,
            width: 2,
          ),
        ),
      ),
    );

    return Theme(
      data: isolatedTheme,
      child: AlertDialog(
        scrollable: scrollable,
        backgroundColor: GavacFormDialogTokens.surface,
        surfaceTintColor: GavacFormDialogTokens.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: GavacFormDialogTokens.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  color: GavacFormDialogTokens.primary,
                  fontSize: 18,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.close,
                size: 20,
                color: GavacFormDialogTokens.labelColor,
              ),
              onPressed: onClose ?? () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: SizedBox(width: maxWidth, child: content),
        actions: actions,
      ),
    );
  }
}

TextStyle gavacFieldTextStyle() {
  return GoogleFonts.plusJakartaSans(
    color: GavacFormDialogTokens.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
}

InputDecoration gavacFormDecoration(
  String label, {
  String? hintText,
  String? suffixText,
  IconData? prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hintText,
    suffixText: suffixText,
    floatingLabelBehavior: FloatingLabelBehavior.auto,
    labelStyle: GoogleFonts.plusJakartaSans(
      color: GavacFormDialogTokens.labelColor,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
    floatingLabelStyle: GoogleFonts.plusJakartaSans(
      color: GavacFormDialogTokens.primary,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
    hintStyle: GoogleFonts.plusJakartaSans(
      color: GavacFormDialogTokens.hintColor,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    suffixStyle: GoogleFonts.plusJakartaSans(
      color: GavacFormDialogTokens.labelColor,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    filled: true,
    fillColor: GavacFormDialogTokens.fieldFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    prefixIcon: prefixIcon == null
        ? null
        : Icon(prefixIcon, size: 18, color: GavacFormDialogTokens.accent),
    suffixIcon: suffixIcon,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: GavacFormDialogTokens.fieldBorder,
        width: 1.5,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: GavacFormDialogTokens.fieldBorder,
        width: 1.5,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: GavacFormDialogTokens.primary,
        width: 2,
      ),
    ),
  );
}

List<Widget> gavacDialogActions({
  required BuildContext context,
  required String confirmLabel,
  required IconData confirmIcon,
  required VoidCallback? onConfirm,
  VoidCallback? onCancel,
  bool isLoading = false,
  String cancelLabel = 'Cancelar',
}) {
  return [
    OutlinedButton.icon(
      onPressed: isLoading
          ? null
          : (onCancel ?? () => Navigator.of(context).pop()),
      icon: const Icon(Icons.close, size: 16),
      label: Text(cancelLabel),
      style: OutlinedButton.styleFrom(
        foregroundColor: GavacFormDialogTokens.primary,
        side: const BorderSide(color: GavacFormDialogTokens.primary),
      ),
    ),
    ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: GavacFormDialogTokens.primary,
        foregroundColor: Colors.white,
      ),
      onPressed: isLoading ? null : onConfirm,
      icon: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(confirmIcon, size: 16),
      label: Text(confirmLabel),
    ),
  ];
}
