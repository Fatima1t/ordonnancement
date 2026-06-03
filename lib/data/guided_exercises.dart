import '../models/atelier_snapshot.dart';

/// Exercice TP : données verrouillées + consignes.
class GuidedExercise {
  const GuidedExercise({
    required this.id,
    required this.titre,
    required this.dureeEstimee,
    required this.consignes,
    required this.snapshot,
    required this.objectifRecommande,
    this.etapes = const [],
  });

  final String id;
  final String titre;
  final String dureeEstimee;
  final List<String> consignes;
  final List<String> etapes;
  final AtelierSnapshot snapshot;
  final String objectifRecommande;
}

/// 3 exercices verrouillés pour travaux pratiques.
const List<GuidedExercise> exercicesGuides = [
  GuidedExercise(
    id: 'tp1_poids_energie',
    titre: 'TP 1 — Poids énergie vs FIFO',
    dureeEstimee: '15 min',
    objectifRecommande: 'Équilibre puis Énergie',
    consignes: [
      'Les données de l’atelier « Petit atelier » sont verrouillées.',
      'Lancez une comparaison avec importances 3-3-3 (équilibre). Notez le rang de FIFO.',
      'Sur la page Calcul, mettez Énergie à 5 et Temps à 0, relancez le classement.',
      'Observez si FIFO reste en tête ou si une règle « économe » (SPT, LPT…) monte.',
    ],
    etapes: [
      'Comparaison équilibre (3-3-3)',
      'Importances 0-5-0',
      'Comparer deux règles FIFO vs la meilleure énergie',
    ],
    snapshot: AtelierSnapshot(
      nbOperations: 3,
      nbJobs: 4,
      nbMachines: 3,
      operationDurations: ['25', '5', '18'],
      jobSequences: ['0,1,2', '2,0,1', '1,2,0', '0,2,1'],
      machineEligibilities: ['0,1', '1,2', '0,2'],
      machineNormalKw: ['120', '30', '80'],
      machineIdleKw: ['40', '10', '25'],
    ),
  ),
  GuidedExercise(
    id: 'tp2_poids_temps',
    titre: 'TP 2 — Priorité au makespan',
    dureeEstimee: '15 min',
    objectifRecommande: 'Temps',
    consignes: [
      'Scénario « Moyen atelier » verrouillé.',
      'Classement avec mode Temps (poids 5-0-0 par défaut).',
      'Repérez la règle n°1 et ouvrez son audit : makespan le plus bas du tableau ?',
      'Testez 0-0-5 sur le pic : le classement change-t-il si toutes les règles ont le même pic ?',
    ],
    etapes: [
      'Mode Temps → comparaison',
      'Noter makespan min / max dans le bandeau',
      'Lire le message sur le pic si identique',
    ],
    snapshot: AtelierSnapshot(
      nbOperations: 4,
      nbJobs: 5,
      nbMachines: 4,
      operationDurations: ['22', '6', '14', '10'],
      jobSequences: ['0,1,2,3', '3,0,1,2', '2,3,0,1', '1,2,3,0', '0,3,2,1'],
      machineEligibilities: ['0,1,2', '1,2,3', '0,2,3', '0,1,3'],
      machineNormalKw: ['110', '25', '85', '40'],
      machineIdleKw: ['38', '8', '28', '14'],
    ),
  ),
  GuidedExercise(
    id: 'tp3_grand_atelier',
    titre: 'TP 3 — Grand atelier et équilibre',
    dureeEstimee: '20 min',
    objectifRecommande: 'Équilibre',
    consignes: [
      'Scénario « Grand atelier » : beaucoup de jobs et de machines.',
      'Lancez la comparaison complète (toutes les règles).',
      'Utilisez « Comparer 2 règles » depuis le classement : FIFO vs MWKR.',
      'Expliquez à l’oral pourquoi les Gantt diffèrent (retards, machines chargées).',
    ],
    etapes: [
      'Comparaison 3-3-3',
      'Comparer FIFO et MWKR côte à côte',
      'Export PDF d’une règle pour le rapport',
    ],
    snapshot: AtelierSnapshot(
      nbOperations: 5,
      nbJobs: 6,
      nbMachines: 5,
      operationDurations: ['28', '5', '20', '8', '14'],
      jobSequences: [
        '0,1,2,3,4',
        '4,2,0,1,3',
        '3,1,4,0,2',
        '2,4,1,3,0',
        '1,0,3,4,2',
        '0,3,2,4,1',
      ],
      machineEligibilities: ['0,1,2', '1,2,3', '2,3,4', '0,3,4', '0,1,4'],
      machineNormalKw: ['130', '18', '95', '40', '50'],
      machineIdleKw: ['45', '6', '32', '14', '16'],
    ),
  ),
];

GuidedExercise? exerciceParId(String id) {
  for (final e in exercicesGuides) {
    if (e.id == id) return e;
  }
  return null;
}
