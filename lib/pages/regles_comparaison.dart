/// Règles d’ordonnancement proposées (alignées sur le backend).
const List<String> reglesComparaisonDisponibles = [
  'FIFO',
  'LIFO',
  'SPT',
  'LPT',
  'MWKR',
  'LWKR',
  'MOPNR',
  'EDD',
  'RANDOM',
];

/// Noms présents dans la réponse comparaison, dans l’ordre standard.
List<String> nomsReglesDansComparaison(List<Map<String, dynamic>> rows) {
  final dansDonnees = rows.map((r) => '${r['nom']}'.trim().toUpperCase()).toSet();
  return reglesComparaisonDisponibles.where(dansDonnees.contains).toList();
}

List<Map<String, dynamic>> filtrerLignesParRegles(
  List<Map<String, dynamic>> rows,
  Set<String> selection,
) {
  final actives = selection.map((s) => s.toUpperCase()).toSet();
  return rows
      .where((r) => actives.contains('${r['nom']}'.trim().toUpperCase()))
      .toList();
}
