/// Validation des listes « 0,1,2 » (séquences jobs, spécialités machines).
class SaisieValidation {
  SaisieValidation._();

  static List<int>? parseListeEntiers(String value) {
    final t = value.trim();
    if (t.isEmpty) return const [];
    if (!RegExp(r'^\d+(\s*,\s*\d+)*$').hasMatch(t)) return null;
    final out = <int>[];
    for (final part in t.split(',')) {
      final n = int.tryParse(part.trim());
      if (n == null) return null;
      out.add(n);
    }
    return out;
  }

  static bool formatListeValide(String value) => parseListeEntiers(value) != null;

  /// Types d'opération autorisés sur une machine (indices 0 … nbOperations−1).
  static String? erreurSpecialitesMachine(
    String value, {
    required int nbOperations,
    required int indexMachine,
  }) {
    final parsed = parseListeEntiers(value);
    if (parsed == null) {
      return 'Format attendu : 0,1,2 (numéros d’opérations)';
    }
    if (parsed.isEmpty) return null;
    final max = nbOperations - 1;
    final invalides = parsed.where((n) => n < 0 || n >= nbOperations).toList();
    if (invalides.isNotEmpty) {
      return 'Op. ${invalides.join(', ')} invalide(s). '
          'Avec $nbOperations opération(s), utilisez uniquement 0 à $max.';
    }
    return null;
  }

  /// Séquence d’opérations d’un job (indices 0 … nbOperations−1).
  static String? erreurSequenceJob(
    String value, {
    required int nbOperations,
    required int indexJob,
  }) {
    final parsed = parseListeEntiers(value);
    if (parsed == null) {
      return 'Format attendu : 0,1,2';
    }
    if (parsed.isEmpty) {
      return 'Au moins une opération';
    }
    final max = nbOperations - 1;
    final invalides = parsed.where((n) => n < 0 || n >= nbOperations).toList();
    if (invalides.isNotEmpty) {
      return 'Op. ${invalides.join(', ')} invalide(s). Utilisez 0 à $max.';
    }
    return null;
  }
}
