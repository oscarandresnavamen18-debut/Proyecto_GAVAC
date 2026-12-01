import '../models/sync_queue_item.dart';

class SyncValidationResult {
  const SyncValidationResult({required this.isValid, this.errorMessage});

  final bool isValid;
  final String? errorMessage;
}

class SyncPayloadValidator {
  static SyncValidationResult validate(SyncQueueItem item) {
    if (item.endpoint.trim().isEmpty || !item.endpoint.startsWith('/')) {
      return const SyncValidationResult(
        isValid: false,
        errorMessage: 'Endpoint invalido en el registro offline.',
      );
    }

    if (item.payload.isEmpty && item.method.toUpperCase() != 'DELETE') {
      return const SyncValidationResult(
        isValid: false,
        errorMessage: 'El registro offline no tiene datos para enviar.',
      );
    }

    final quantity = item.payload['quantity'];
    if (quantity is num && quantity <= 0) {
      return const SyncValidationResult(
        isValid: false,
        errorMessage: 'La cantidad debe ser mayor que cero.',
      );
    }

    final animalId = item.payload['animal_id'];
    if (item.payload.containsKey('animal_id') &&
        (animalId == null || (animalId is int && animalId <= 0))) {
      return const SyncValidationResult(
        isValid: false,
        errorMessage: 'Falta un animal valido asociado al registro.',
      );
    }

    return const SyncValidationResult(isValid: true);
  }
}
