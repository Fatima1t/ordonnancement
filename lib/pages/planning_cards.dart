import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

Widget buildCarteDureesServeur(Map<String, dynamic> data) {
  final du = data['durees_utilisees'];
  if (du is! Map) {
    return const SizedBox.shrink();
  }
  final map = Map<String, dynamic>.from(du);
  final keys = map.keys.toList()
    ..sort((a, b) {
      final ia = int.tryParse(a.toString()) ?? -1;
      final ib = int.tryParse(b.toString()) ?? -1;
      if (ia >= 0 && ib >= 0) {
        return ia.compareTo(ib);
      }
      return a.toString().compareTo(b.toString());
    });
  final resume = data['resume'] as Map<String, dynamic>?;
  return Card(
    color: AppPalette.teal50,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.fact_check_rounded, size: 20, color: AppPalette.teal600),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Durées reçues par le serveur',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...keys.map(
            (k) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('Type $k : ${map[k]} min', style: const TextStyle(fontSize: 13)),
            ),
          ),
          if (resume != null && resume['somme_durees_operations'] != null) ...[
            const SizedBox(height: 6),
            Text(
              'Somme des durées : ${resume['somme_durees_operations']} min',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppPalette.slate600),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Plusieurs règles peuvent produire exactement le même Gantt ; le backend envoie [planning_signature].
Widget? buildCarteReglesMemePlanning(List<Map<String, dynamic>> rows) {
  final sig = <String, List<String>>{};
  for (final r in rows) {
    final s = r['planning_signature']?.toString();
    if (s == null || s.isEmpty) continue;
    sig.putIfAbsent(s, () => []).add('${r['nom']}');
  }
  final groupes = sig.entries.where((e) => e.value.length > 1).toList();
  if (groupes.isEmpty) return null;
  return Card(
    color: AppPalette.amber100,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.copy_all_outlined, size: 20, color: AppPalette.slate900),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Plusieurs règles, même planning',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Les groupes ci-dessous partagent exactement le même ordonnancement.',
            style: TextStyle(fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 8),
          ...groupes.map(
            (e) {
              final noms = List<String>.from(e.value)..sort();
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• ${noms.join(', ')}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              );
            },
          ),
        ],
      ),
    ),
  );
}
