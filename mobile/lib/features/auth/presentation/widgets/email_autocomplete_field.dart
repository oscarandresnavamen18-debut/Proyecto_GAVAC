import 'package:material_ui/material_ui.dart';
import 'package:gestion_ganadera/core/theme/gavac_colors.dart';
class EmailAutocompleteField extends StatefulWidget {
  const EmailAutocompleteField({
    super.key,
    required this.controller,
    this.hintText = 'correo@ejemplo.com',
    this.fillColor = const Color(0xFF172623),
    this.borderColor = const Color(0xFF2E6F4E),
    this.focusedBorderColor = const Color(0xFF4BA373),
    this.textColor,
    this.domains = const [
      'gmail.com',
      'hotmail.com',
      'outlook.com',
      'yahoo.com',
      'icloud.com',
    ],
  });

  final TextEditingController controller;
  final String hintText;
  final Color fillColor;
  final Color borderColor;
  final Color focusedBorderColor;
  final Color? textColor;
  final List<String> domains;

  @override
  State<EmailAutocompleteField> createState() => _EmailAutocompleteFieldState();
}

class _EmailAutocompleteFieldState extends State<EmailAutocompleteField> {
  TextEditingController? _internalController;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onParentChanged);
  }

  @override
  void didUpdateWidget(covariant EmailAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onParentChanged);
      widget.controller.addListener(_onParentChanged);
    }
  }

  void _onParentChanged() {
    final internal = _internalController;
    if (internal == null || _syncing) return;
    if (internal.text != widget.controller.text) {
      _syncing = true;
      internal.value = widget.controller.value;
      _syncing = false;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onParentChanged);
    super.dispose();
  }

  Widget _buildAutocomplete(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedTextColor =
        widget.textColor ??
        (isDark
            ? const Color(0xFFF1F5F9)
            : (Theme.of(context).textTheme.bodyMedium?.color ??
                  const Color(0xFF0F172A)));

    return Autocomplete<String>(
      optionsBuilder: (TextEditingValue value) {
        final text = value.text.trim();
        final atIndex = text.indexOf('@');
        if (atIndex == -1) return const Iterable<String>.empty();

        final typedDomain = text.substring(atIndex + 1).toLowerCase();
        return widget.domains
            .where((d) => d.startsWith(typedDomain))
            .map((d) => '${text.substring(0, atIndex + 1)}$d')
            .where((candidate) => candidate != text);
      },
      onSelected: (String selection) {
        widget.controller.text = selection;
        widget.controller.selection = TextSelection.fromPosition(
          TextPosition(offset: selection.length),
        );
      },
      fieldViewBuilder: (context, fieldController, focusNode, onSubmitted) {
        _internalController = fieldController;
        if (fieldController.text.isEmpty && widget.controller.text.isNotEmpty) {
          fieldController.text = widget.controller.text;
        }
        return Material(
          type: MaterialType.transparency,
          child: TextFormField(
            controller: fieldController,
            focusNode: focusNode,
            keyboardType: TextInputType.emailAddress,
            cursorColor: GavacColors.primary,
            autofillHints: const [AutofillHints.email],
            style: TextStyle(color: resolvedTextColor),
            onChanged: (_) {
              if (_syncing) return;
              _syncing = true;
              widget.controller.value = fieldController.value;
              _syncing = false;
            },
            onFieldSubmitted: (_) => onSubmitted(),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Este campo es obligatorio';
              }
              return null;
            },
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: const TextStyle(color: Color(0xFF8FA39E)),
              prefixIcon: const Icon(
                Icons.email_outlined,
                color: Color(0xFF8FA39E),
              ),
              filled: true,
              fillColor: widget.fillColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: widget.focusedBorderColor,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: const Color(0xFF13201E),
            elevation: 6,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200, maxWidth: 420),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    title: Text(
                      option,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasMaterialLoc =
        Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) !=
        null;

    if (hasMaterialLoc) {
      return _buildAutocomplete(context);
    }

    return Localizations(
      locale: const Locale('es', 'CO'),
      delegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Builder(builder: _buildAutocomplete),
    );
  }
}




