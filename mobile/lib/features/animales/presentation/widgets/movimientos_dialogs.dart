import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/gavac_colors.dart';
import '../../../../core/voice/voice_dictation_directory.dart';
import '../../../../core/widgets/voice_dictation_button.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/gavac_form_dialog.dart';
import '../../data/services/animal_api_service.dart';
import '../../data/services/potreros_api_service.dart';

/// Datos elegidos en el diálogo de mover animales.
class MoverAnimalesDatos {
  const MoverAnimalesDatos({
    required this.animalIds,
    required this.destinoId,
    required this.fecha,
    this.notas,
  });

  final List<int> animalIds;
  // null = sin potrero.
  final int? destinoId;
  final DateTime fecha;
  final String? notas;
}

/// Datos elegidos en el diálogo de salida.
class SalidaDatos {
  const SalidaDatos({
    required this.tipo,
    required this.fecha,
    this.precio,
    this.comprador,
    this.causa,
    this.notas,
  });

  // VENTA o MUERTE.
  final String tipo;
  final DateTime fecha;
  final double? precio;
  final String? comprador;
  final String? causa;
  final String? notas;
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: gavacFormDecoration(
          label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(formatDate(value), style: gavacFieldTextStyle()),
      ),
    );
  }
}

/// Elige animales, potrero de destino, fecha y nota. Devuelve null si se cancela.
Future<MoverAnimalesDatos?> showMoverAnimalesDialog(
  BuildContext context, {
  required List<AnimalRecord> animales,
  required List<Potrero> potreros,
  required String Function(int?) nombrePotrero,
  int? preseleccionado,
}) {
  final seleccion = <int>{?preseleccionado};
  final notasController = TextEditingController();
  int? destino = potreros.isEmpty ? null : potreros.first.id;
  // Filtro por potrero de origen: -1 = todos.
  var origen = -1;
  var fecha = DateTime.now();

  return showDialog<MoverAnimalesDatos>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        final visibles = animales
            .where((a) => origen == -1 || (a.loteId ?? 0) == origen)
            .toList();
        final todosMarcados =
            visibles.isNotEmpty &&
            visibles.every((a) => seleccion.contains(a.id));
        return GavacFormDialog(
          title: 'Mover animales de potrero',
          icon: Icons.swap_horiz_rounded,
          iconBgColor: GavacColors.infoBg,
          maxWidth: 520,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: destino,
                dropdownColor: GavacFormDialogTokens.surface,
                style: gavacFieldTextStyle(),
                decoration: gavacFormDecoration('Mover a'),
                items: [
                  for (final potrero in potreros)
                    DropdownMenuItem<int?>(
                      value: potrero.id,
                      child: Text(
                        '${potrero.nombre} (${potrero.animales})',
                        overflow: TextOverflow.ellipsis,
                        style: gavacFieldTextStyle(),
                      ),
                    ),
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(
                      'Sin potrero',
                      overflow: TextOverflow.ellipsis,
                      style: gavacFieldTextStyle(),
                    ),
                  ),
                ],
                onChanged: (v) => setDialogState(() => destino = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _DateField(
                      label: 'Fecha del movimiento',
                      value: fecha,
                      onPick: (d) => setDialogState(() => fecha = d),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: origen,
                      dropdownColor: GavacFormDialogTokens.surface,
                      style: gavacFieldTextStyle(),
                      decoration: gavacFormDecoration('Mostrar animales de'),
                      items: [
                        DropdownMenuItem(
                          value: -1,
                          child: Text(
                            'Todos',
                            overflow: TextOverflow.ellipsis,
                            style: gavacFieldTextStyle(),
                          ),
                        ),
                        for (final potrero in potreros)
                          DropdownMenuItem(
                            value: potrero.id,
                            child: Text(
                              potrero.nombre,
                              overflow: TextOverflow.ellipsis,
                              style: gavacFieldTextStyle(),
                            ),
                          ),
                        DropdownMenuItem(
                          value: 0,
                          child: Text(
                            'Sin potrero',
                            overflow: TextOverflow.ellipsis,
                            style: gavacFieldTextStyle(),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => origen = v ?? -1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notasController,
                style: gavacFieldTextStyle(),
                decoration: gavacFormDecoration('Nota', hintText: 'Ej. Rotación de pastos', suffixIcon: VoiceDictationButton(controller: notasController, fieldContext: VoiceFieldContext.textoLibre)),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: todosMarcados,
                title: Text(
                  'Seleccionar los ${visibles.length} mostrados',
                  style: gavacFieldTextStyle(),
                ),
                onChanged: (v) => setDialogState(() {
                  for (final a in visibles) {
                    v == true
                        ? seleccion.add(a.id)
                        : seleccion.remove(a.id);
                  }
                }),
              ),
              const Divider(height: 1),
              for (final animal in visibles)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: seleccion.contains(animal.id),
                  title: Text(
                    animal.chapeta,
                    style: gavacFieldTextStyle(),
                  ),
                  subtitle: Text(
                    nombrePotrero(animal.loteId),
                    style: const TextStyle(color: GavacColors.textSecondary),
                  ),
                  onChanged: (v) => setDialogState(() {
                    v == true
                        ? seleccion.add(animal.id)
                        : seleccion.remove(animal.id);
                  }),
                ),
            ],
          ),
          actions: gavacDialogActions(
            context: dialogContext,
            confirmLabel: 'Mover ${seleccion.length}',
            confirmIcon: Icons.swap_horiz_rounded,
            onConfirm: seleccion.isEmpty
                ? null
                : () => Navigator.pop(
                    dialogContext,
                    MoverAnimalesDatos(
                      animalIds: seleccion.toList(),
                      destinoId: destino,
                      fecha: fecha,
                      notas: notasController.text,
                    ),
                  ),
          ),
        );
      },
    ),
  );
}

/// Registra la venta o la muerte de un animal. Devuelve null si se cancela.
Future<SalidaDatos?> showSalidaDialog(
  BuildContext context, {
  required String chapeta,
}) {
  final formKey = GlobalKey<FormState>();
  final precioController = TextEditingController();
  final compradorController = TextEditingController();
  final causaController = TextEditingController();
  final notasController = TextEditingController();
  var tipo = 'VENTA';
  var fecha = DateTime.now();

  return showDialog<SalidaDatos>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        final venta = tipo == 'VENTA';
        return GavacFormDialog(
          title: 'Salida de $chapeta',
          icon: venta ? Icons.sell_outlined : Icons.heart_broken_outlined,
          iconBgColor: venta ? GavacColors.infoBg : GavacColors.dangerBg,
          maxWidth: 460,
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'VENTA',
                      label: Text('Venta'),
                      icon: Icon(Icons.sell_outlined),
                    ),
                    ButtonSegment(
                      value: 'MUERTE',
                      label: Text('Muerte'),
                      icon: Icon(Icons.heart_broken_outlined),
                    ),
                  ],
                  selected: {tipo},
                  onSelectionChanged: (v) =>
                      setDialogState(() => tipo = v.first),
                ),
                const SizedBox(height: 16),
                _DateField(
                  label: venta ? 'Fecha de la venta' : 'Fecha de la muerte',
                  value: fecha,
                  onPick: (d) => setDialogState(() => fecha = d),
                ),
                const SizedBox(height: 12),
                if (venta) ...[
                  TextFormField(
                    controller: precioController,
                    keyboardType: TextInputType.number,
                    style: gavacFieldTextStyle(),
                    decoration: gavacFormDecoration('Precio de venta (\$)', hintText: 'Ej. 3500000', suffixIcon: VoiceDictationButton(controller: precioController, fieldContext: VoiceFieldContext.precio)),
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (text.isEmpty) return null;
                      return _parsePrecio(text) == null
                          ? 'Escribe solo el número, ej. 3500000'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: compradorController,
                    style: gavacFieldTextStyle(),
                    decoration: gavacFormDecoration('Comprador', suffixIcon: VoiceDictationButton(controller: compradorController, fieldContext: VoiceFieldContext.textoLibre)),
                  ),
                ] else
                  TextFormField(
                    controller: causaController,
                    style: gavacFieldTextStyle(),
                    decoration: gavacFormDecoration('Causa de la muerte *', suffixIcon: VoiceDictationButton(controller: causaController, fieldContext: VoiceFieldContext.causa)),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Indica la causa' : null,
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notasController,
                  maxLines: 2,
                  style: gavacFieldTextStyle(),
                  decoration: gavacFormDecoration('Observaciones', suffixIcon: VoiceDictationButton(controller: notasController, fieldContext: VoiceFieldContext.textoLibre)),
                ),
              ],
            ),
          ),
          actions: gavacDialogActions(
            context: dialogContext,
            confirmLabel: venta ? 'Registrar venta' : 'Registrar muerte',
            confirmIcon: Icons.save_outlined,
            onConfirm: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(
                dialogContext,
                SalidaDatos(
                  tipo: tipo,
                  fecha: fecha,
                  precio: venta ? _parsePrecio(precioController.text) : null,
                  comprador: venta ? compradorController.text : null,
                  causa: venta ? null : causaController.text,
                  notas: notasController.text,
                ),
              );
            },
          ),
        );
      },
    ),
  );
}

/// Acepta "3500000", "3.500.000" o "$ 3.500.000,50".
double? _parsePrecio(String text) {
  final cleaned = text.replaceAll(RegExp(r'[\$\s.]'), '').replaceAll(',', '.');
  final value = double.tryParse(cleaned);
  return value != null && value >= 0 ? value : null;
}



