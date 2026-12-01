import '../models/sync_queue_item.dart';

enum SyncValidationOutcome { valid, needsReview, invalid }

class SyncValidationResult {
  const SyncValidationResult({
    required this.outcome,
    this.message,
  });

  final SyncValidationOutcome outcome;
  final String? message;

  bool get isValid => outcome == SyncValidationOutcome.valid;
  bool get requiresReview => outcome == SyncValidationOutcome.needsReview;
  String? get errorMessage => message;
}

class SyncPayloadValidator {
  static const num _maxReasonableQuantity = 5000;
  static const num _maxReasonableHeads = 5000;

  static SyncValidationResult validate(
    SyncQueueItem item, {
    int? referenceHeadCount,
  }) {
    if (item.endpoint.trim().isEmpty || !item.endpoint.startsWith('/')) {
      return const SyncValidationResult(
        outcome: SyncValidationOutcome.invalid,
        message: 'Endpoint invalido en el registro offline.',
      );
    }

    if (item.payload.isEmpty && item.method.toUpperCase() != 'DELETE') {
      return const SyncValidationResult(
        outcome: SyncValidationOutcome.invalid,
        message: 'El registro offline no tiene datos para enviar.',
      );
    }

    final quantity = item.payload['quantity'];
    if (quantity is num && quantity <= 0) {
      return const SyncValidationResult(
        outcome: SyncValidationOutcome.invalid,
        message: 'La cantidad debe ser mayor que cero.',
      );
    }

    final animalId = item.payload['animal_id'];
    if (item.payload.containsKey('animal_id') &&
        (animalId == null || (animalId is int && animalId <= 0))) {
      return const SyncValidationResult(
        outcome: SyncValidationOutcome.invalid,
        message: 'Falta un animal valido asociado al registro.',
      );
    }

    if (quantity is num) {
      if (referenceHeadCount != null && referenceHeadCount > 0) {
        final allowedCap = referenceHeadCount * 10;
        if (quantity > allowedCap) {
          return SyncValidationResult(
            outcome: SyncValidationOutcome.needsReview,
            message:
                'Cantidad ($quantity) muy superior al inventario de referencia ($referenceHeadCount). Requiere verificacion antes de subir.',
          );
        }
      }
      if (quantity > _maxReasonableQuantity) {
        return SyncValidationResult(
          outcome: SyncValidationOutcome.needsReview,
          message:
              'Cantidad ($quantity) fuera del rango habitual. Verifica el dato antes de subirlo al registro.',
        );
      }
    }

    final heads = item.payload['heads'] ?? item.payload['head_count'] ?? item.payload['cantidad_cabezas'];
    if (heads is num) {
      if (heads <= 0) {
        return const SyncValidationResult(
          outcome: SyncValidationOutcome.invalid,
          message: 'El numero de cabezas debe ser mayor que cero.',
        );
      }
      if (referenceHeadCount != null && referenceHeadCount > 0) {
        final maxAllowedHeads = referenceHeadCount * 3;
        if (heads > maxAllowedHeads) {
          return SyncValidationResult(
            outcome: SyncValidationOutcome.needsReview,
            message:
                'Se registraron $heads cabezas frente a $referenceHeadCount de referencia. Confirma este dato antes de subir.',
          );
        }
      }
      if (heads > _maxReasonableHeads) {
        return SyncValidationResult(
          outcome: SyncValidationOutcome.needsReview,
          message:
              'El numero de cabezas ($heads) parece atipico. Requiere verificacion antes de consolidar.',
        );
      }
    }

    return const SyncValidationResult(outcome: SyncValidationOutcome.valid);
  }
}
