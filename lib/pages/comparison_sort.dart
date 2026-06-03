import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'objectif_planification.dart';

/// Comment la liste des règles est ordonnée à l’écran.
enum ModeClassementComparaison {
  /// w₁×norm(temps) + w₂×norm(énergie) + w₃×norm(pic)
  scorePondere,
  /// Valeur makespan croissante (poids ignorés)
  makespan,
  /// Valeur énergie croissante (poids ignorés)
  energie,
}

/// Met en évidence la colonne la plus liée au mode (repère visuel).
Widget celluleTriee(ObjectifPlanification actif, ObjectifPlanification colonne, Widget child) {
  if (actif != colonne) {
    return child;
  }
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: BoxDecoration(
      color: AppPalette.amber100,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: AppPalette.amber400.withValues(alpha: 0.6)),
    ),
    child: child,
  );
}

/// Lit la liste comparaison depuis la réponse API (formats JSON variés).
List<Map<String, dynamic>> lireLignesComparaison(Map<String, dynamic> data) {
  final raw = data['comparaison'];
  if (raw is! List) return const [];
  final lignes = <Map<String, dynamic>>[];
  for (final item in raw) {
    if (item is Map<String, dynamic>) {
      lignes.add(item);
    } else if (item is Map) {
      lignes.add(Map<String, dynamic>.from(item));
    }
  }
  return lignes;
}

/// Lit makespan / énergie / pic depuis la réponse API (num ou chaîne).
double lireMetriqueComparaison(Map<String, dynamic> row, String cle) {
  final v = row[cle];
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) {
    return double.tryParse(v.trim().replaceAll(',', '.')) ?? 0.0;
  }
  return 0.0;
}

double _msRow(Map<String, dynamic> r) => lireMetriqueComparaison(r, 'makespan');
double _energieRow(Map<String, dynamic> r) => lireMetriqueComparaison(r, 'energie');
double _picRow(Map<String, dynamic> r) => lireMetriqueComparaison(r, 'parallelisme_max');

/// Normalisation min-max : 0 = meilleure valeur (min), 1 = pire (max).
/// Formule : C = (valeur − min) / (max − min)
double normMinMax(double valeur, double min, double max) {
  if (max <= min) return 0.0;
  return ((valeur - min) / (max - min)).clamp(0.0, 1.0);
}

/// Explication affichée : normalisation min-max puis multiplication par l’importance.
const String texteFormuleNormalisation =
    'C = (valeur − min) / (max − min)  →  0 = meilleur, 1 = pire';

const String texteFormuleScore =
    'Score = importance₁ × C₁ + importance₂ × C₂ + importance₃ × C₃';

const String texteMethodeCalculScore =
    '$texteFormuleNormalisation\n$texteFormuleScore\n'
    'Plus le score est bas, mieux c’est.';

class _BornesComparaison {
  const _BornesComparaison({
    required this.minM,
    required this.maxM,
    required this.minE,
    required this.maxE,
    required this.minP,
    required this.maxP,
  });

  final double minM;
  final double maxM;
  final double minE;
  final double maxE;
  final double minP;
  final double maxP;

  factory _BornesComparaison.fromRows(List<Map<String, dynamic>> rows) {
    final mss = rows.map(_msRow).toList();
    final emps = rows.map(_energieRow).toList();
    final pics = rows.map(_picRow).toList();
    return _BornesComparaison(
      minM: mss.reduce((a, b) => a < b ? a : b),
      maxM: mss.reduce((a, b) => a > b ? a : b),
      minE: emps.reduce((a, b) => a < b ? a : b),
      maxE: emps.reduce((a, b) => a > b ? a : b),
      minP: pics.reduce((a, b) => a < b ? a : b),
      maxP: pics.reduce((a, b) => a > b ? a : b),
    );
  }
}

/// Détail du score pondéré (calcul continu, plus précis que les seuls rangs entiers).
class DetailScoreComparaison {
  const DetailScoreComparaison({
    required this.total,
    required this.normTemps,
    required this.normEnergie,
    required this.normPic,
    required this.partTemps,
    required this.partEnergie,
    required this.partPic,
  });

  final double total;
  /// Valeur normalisée 0..1 (0 = meilleur du tableau).
  final double normTemps;
  final double normEnergie;
  final double normPic;
  /// Contribution au score : poids × norme.
  final double partTemps;
  final double partEnergie;
  final double partPic;
}

int _nbPoidsActifs(double wT, double wE, double wP) {
  return (wT > 0 ? 1 : 0) + (wE > 0 ? 1 : 0) + (wP > 0 ? 1 : 0);
}

/// Calcule normes 0..1 et score = w₁·C₁ + w₂·C₂ + w₃·C₃ (plus bas = meilleur).
DetailScoreComparaison calculerDetailScore(
  Map<String, dynamic> row,
  List<Map<String, dynamic>> rows, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
}) {
  final bornes = _BornesComparaison.fromRows(rows);
  final nM = normMinMax(_msRow(row), bornes.minM, bornes.maxM);
  final nE = normMinMax(_energieRow(row), bornes.minE, bornes.maxE);
  final picInutile = bornes.maxP <= bornes.minP;
  final nP = picInutile ? 0.0 : normMinMax(_picRow(row), bornes.minP, bornes.maxP);
  final pT = poidsTemps * nM;
  final pE = poidsEnergie * nE;
  final pP = picInutile ? 0.0 : poidsPic * nP;
  return DetailScoreComparaison(
    total: pT + pE + pP,
    normTemps: nM,
    normEnergie: nE,
    normPic: nP,
    partTemps: pT,
    partEnergie: pE,
    partPic: pP,
  );
}

/// Libellé : Score = poids × norme (+ …) = total.
String libelleScorePondere(
  DetailScoreComparaison d, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
  bool picVarie = true,
}) {
  final termes = <String>[];
  if (poidsTemps > 0) {
    termes.add('${poidsTemps.round()}×${d.normTemps.toStringAsFixed(2)}');
  }
  if (poidsEnergie > 0) {
    termes.add('${poidsEnergie.round()}×${d.normEnergie.toStringAsFixed(2)}');
  }
  if (poidsPic > 0 && picVarie) {
    termes.add('${poidsPic.round()}×${d.normPic.toStringAsFixed(2)}');
  }
  if (termes.isEmpty) {
    return 'Score = ${d.total.toStringAsFixed(3)}';
  }
  return 'Score = ${termes.join(' + ')} = ${d.total.toStringAsFixed(3)}';
}

/// Score pour le tri (identique à [calculerDetailScore].total).
double scorePourTri(
  Map<String, dynamic> row,
  List<Map<String, dynamic>> rows, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
}) {
  return calculerDetailScore(
    row,
    rows,
    poidsTemps: poidsTemps,
    poidsEnergie: poidsEnergie,
    poidsPic: poidsPic,
  ).total;
}

/// Score affiché (plus bas = meilleur).
double? scoreComparaison(
  Map<String, dynamic> row,
  List<Map<String, dynamic>> rows,
  ObjectifPlanification objectif, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
}) {
  if (rows.isEmpty) return null;
  return calculerDetailScore(
    row,
    rows,
    poidsTemps: poidsTemps,
    poidsEnergie: poidsEnergie,
    poidsPic: poidsPic,
  ).total;
}

List<Map<String, dynamic>> _trierParMetrique(
  List<Map<String, dynamic>> rows,
  double Function(Map<String, dynamic>) lire,
) {
  if (rows.isEmpty) return rows;
  final copy = [...rows];
  copy.sort((a, b) {
    final c = lire(a).compareTo(lire(b));
    if (c != 0) return c;
    return '${a['nom']}'.compareTo('${b['nom']}');
  });
  return copy;
}

/// Trie selon le mode d’affichage choisi.
List<Map<String, dynamic>> trierLignesComparaison(
  List<Map<String, dynamic>> rows,
  ModeClassementComparaison mode, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
}) {
  switch (mode) {
    case ModeClassementComparaison.makespan:
      return _trierParMetrique(rows, _msRow);
    case ModeClassementComparaison.energie:
      return _trierParMetrique(rows, _energieRow);
    case ModeClassementComparaison.scorePondere:
      return trierComparaisonPourObjectif(
        rows,
        ObjectifPlanification.equilibre,
        poidsTemps: poidsTemps,
        poidsEnergie: poidsEnergie,
        poidsPic: poidsPic,
      );
  }
}

/// Nombre de règles dont la position change entre deux ordres (même longueur).
int compterChangementsOrdre(
  List<Map<String, dynamic>> avant,
  List<Map<String, dynamic>> apres,
) {
  if (avant.length != apres.length) return apres.length;
  var n = 0;
  for (var i = 0; i < avant.length; i++) {
    if ('${avant[i]['nom']}' != '${apres[i]['nom']}') n++;
  }
  return n;
}

/// Trie les règles : score = w₁×norm(makespan) + w₂×norm(énergie) + w₃×norm(pic).
List<Map<String, dynamic>> trierComparaisonPourObjectif(
  List<Map<String, dynamic>> rows,
  ObjectifPlanification objectif, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
}) {
  if (rows.isEmpty) return rows;
  final copy = [...rows];

  copy.sort((a, b) {
    final scoreA = scorePourTri(
      a,
      rows,
      poidsTemps: poidsTemps,
      poidsEnergie: poidsEnergie,
      poidsPic: poidsPic,
    );
    final scoreB = scorePourTri(
      b,
      rows,
      poidsTemps: poidsTemps,
      poidsEnergie: poidsEnergie,
      poidsPic: poidsPic,
    );
    final c = scoreA.compareTo(scoreB);
    if (c != 0) return c;
    return '${a['nom']}'.compareTo('${b['nom']}');
  });
  return copy;
}

/// Toutes les règles ont exactement le même triplet makespan / énergie / pic.
bool toutesReglesMemesMetriques(List<Map<String, dynamic>> rows) {
  if (rows.length < 2) return rows.isNotEmpty;
  final ref = (
    lireMetriqueComparaison(rows.first, 'makespan'),
    lireMetriqueComparaison(rows.first, 'energie'),
    lireMetriqueComparaison(rows.first, 'parallelisme_max'),
  );
  for (final r in rows.skip(1)) {
    final t = (
      lireMetriqueComparaison(r, 'makespan'),
      lireMetriqueComparaison(r, 'energie'),
      lireMetriqueComparaison(r, 'parallelisme_max'),
    );
    if (t != ref) return false;
  }
  return true;
}

/// Règle avec la meilleure valeur (la plus basse) pour une métrique.
Map<String, dynamic>? meilleureRegleSurMetrique(
  List<Map<String, dynamic>> rows,
  String cle,
) {
  if (rows.isEmpty) return null;
  final copy = [...rows]
    ..sort((a, b) => lireMetriqueComparaison(a, cle).compareTo(lireMetriqueComparaison(b, cle)));
  return copy.first;
}

/// Poids par défaut (échelle 0–5 : 0 = ignoré, 5 = très important).
({double temps, double energie, double pic}) poidsParDefautPourObjectif(
  ObjectifPlanification objectif,
) {
  switch (objectif) {
    case ObjectifPlanification.temps:
      return (temps: 5, energie: 0, pic: 0);
    case ObjectifPlanification.energie:
      return (temps: 0, energie: 5, pic: 0);
    case ObjectifPlanification.equilibre:
      return (temps: 3, energie: 3, pic: 3);
  }
}

/// Mode de tri : toujours somme pondérée (les modes fixent les poids par défaut).
ModeClassementComparaison modeTriPourObjectif(ObjectifPlanification objectif) =>
    ModeClassementComparaison.scorePondere;

/// Au moins deux règles ont des valeurs différentes pour cette métrique.
bool metriqueVarieEntreRegles(List<Map<String, dynamic>> rows, String cle) {
  if (rows.length < 2) return false;
  return rows.map((r) => lireMetriqueComparaison(r, cle)).toSet().length > 1;
}

/// Explication quand le pic de parallélisme est identique pour toutes les règles.
String? messagePicParallelismeIdentique(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty || metriqueVarieEntreRegles(rows, 'parallelisme_max')) {
    return null;
  }
  final pic = lireMetriqueComparaison(rows.first, 'parallelisme_max');
  final picAff = pic == pic.roundToDouble() ? '${pic.toInt()}' : pic.toStringAsFixed(1);
  return 'Toutes les règles ont le même pic de parallélisme ($picAff opérations en parallèle au maximum). '
      'Le curseur reste réglable, mais il ne changera pas le classement pour cette simulation. '
      'Un scénario plus chargé (plus d’opérations ou de machines) peut donner des pics différents.';
}

/// Message si les poids ne peuvent pas changer le classement (données identiques).
String? messagePoidsSansEffet(
  List<Map<String, dynamic>> rows,
  ObjectifPlanification objectif,
) {
  if (rows.length < 2) return null;

  final varM = metriqueVarieEntreRegles(rows, 'makespan');
  final varE = metriqueVarieEntreRegles(rows, 'energie');
  final varP = metriqueVarieEntreRegles(rows, 'parallelisme_max');

  if (!varM && !varE && !varP) {
    return 'Toutes les règles ont exactement le même makespan, la même énergie et le même pic. '
        'Les poids ne peuvent pas changer le classement.';
  }

  final inutiles = <String>[];
  if (!varM) inutiles.add('w₁ (makespan)');
  if (!varE) inutiles.add('w₂ (énergie)');
  if (!varP) inutiles.add('w₃ (pic)');
  if (inutiles.isEmpty) return null;

  return 'Identique pour toutes les règles : ${inutiles.join(', ')} n’aura aucun effet.';
}

/// Résumé des min / max affiché pour diagnostiquer les données.
String resumeMetriquesComparaison(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty) return 'Aucune règle dans la comparaison.';
  final b = _BornesComparaison.fromRows(rows);
  return 'Makespan : ${b.minM} → ${b.maxM} min | Énergie : ${b.minE} → ${b.maxE} kWh | Pic : ${b.minP} → ${b.maxP} | ${rows.length} règles';
}

/// Chaîne d’ordre des règles pour un jeu de poids.
String ordreReglesPourPoids(
  List<Map<String, dynamic>> rows, {
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
}) {
  return trierComparaisonPourObjectif(
    rows,
    ObjectifPlanification.equilibre,
    poidsTemps: poidsTemps,
    poidsEnergie: poidsEnergie,
    poidsPic: poidsPic,
  ).map((r) => '${r['nom']}').join(' → ');
}

/// Vrai si les poids « temps » vs « énergie » produisent un ordre différent.
bool classementPeutChangerAvecPoids(List<Map<String, dynamic>> rows) {
  if (rows.length < 2) return false;
  final ordreTemps = ordreReglesPourPoids(rows, poidsTemps: 5, poidsEnergie: 0, poidsPic: 0);
  final ordreEnergie = ordreReglesPourPoids(rows, poidsTemps: 0, poidsEnergie: 5, poidsPic: 0);
  return ordreTemps != ordreEnergie;
}

/// Diagnostic affiché à l’utilisateur.
String diagnosticClassementPossible(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty) return 'Aucune règle à classer.';
  if (rows.length < 2) return 'Une seule règle : le classement ne peut pas changer.';

  final varM = metriqueVarieEntreRegles(rows, 'makespan');
  final varE = metriqueVarieEntreRegles(rows, 'energie');
  final varP = metriqueVarieEntreRegles(rows, 'parallelisme_max');

  if (!varM && !varE && !varP) {
    return 'Toutes les règles ont les mêmes valeurs : le classement ne peut pas bouger. '
        'Relancez une comparaison avec un autre scénario (accueil).';
  }

  if (classementPeutChangerAvecPoids(rows)) {
    return 'Vos données permettent un changement de classement. '
        'Utilisez les boutons 5-0-0 puis 0-5-0 : l’ordre ci-dessous doit changer.';
  }

  return 'Makespan et énergie donnent le même ordre pour toutes les règles : '
      'les poids ont peu d’effet. Essayez le bouton « Priorité pic » ou changez le scénario.';
}

/// Vrai si le classement « temps seul » et « énergie seule » sont identiques.
bool ordreTempsIdentiqueAOrdreEnergie(List<Map<String, dynamic>> rows) {
  if (rows.length < 2) return true;
  final ordreTemps = ordreReglesPourPoids(rows, poidsTemps: 5, poidsEnergie: 0, poidsPic: 0);
  final ordreEnergie = ordreReglesPourPoids(rows, poidsTemps: 0, poidsEnergie: 5, poidsPic: 0);
  return ordreTemps == ordreEnergie;
}

/// Libellé court pour expliquer comment le tri est calculé.
String libelleModeTri({
  required double poidsTemps,
  required double poidsEnergie,
  required double poidsPic,
  required bool picVarie,
}) {
  final actifs = _nbPoidsActifs(poidsTemps, poidsEnergie, picVarie ? poidsPic : 0);
  if (actifs == 0) {
    return 'Aucune importance > 0 : ordre alphabétique des règles.';
  }
  if (actifs == 1) {
    if (poidsTemps > 0) return 'Un seul critère actif → tri sur le makespan (plus bas = meilleur).';
    if (poidsEnergie > 0) return 'Un seul critère actif → tri sur l’énergie (plus bas = meilleur).';
    return 'Un seul critère actif → tri sur le pic (plus bas = meilleur).';
  }
  return 'Plusieurs critères actifs → score = w₁×norm(temps) + w₂×norm(énergie) + w₃×norm(pic).';
}

/// Rang 1 = meilleur sur ce critère (affichage).
int rangSurMetrique(
  Map<String, dynamic> row,
  List<Map<String, dynamic>> rows,
  String cle,
) {
  final sorted = [...rows]
    ..sort((a, b) => lireMetriqueComparaison(a, cle).compareTo(lireMetriqueComparaison(b, cle)));
  final nom = '${row['nom']}';
  for (var i = 0; i < sorted.length; i++) {
    if ('${sorted[i]['nom']}' == nom) return i + 1;
  }
  return rows.length;
}
