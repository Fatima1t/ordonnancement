/// Fiche mémo : règles d’ordonnancement (FJSP).
class FicheRegle {
  const FicheRegle({
    required this.code,
    required this.nomComplet,
    required this.resume,
    required this.favorableQuand,
    required this.limites,
  });

  final String code;
  final String nomComplet;
  final String resume;
  final String favorableQuand;
  final String limites;
}

const List<FicheRegle> ficheReglesOrdonnancement = [
  FicheRegle(
    code: 'FIFO',
    nomComplet: 'First In, First Out',
    resume: 'Traite les jobs dans l’ordre d’arrivée (file d’attente).',
    favorableQuand: 'Atelier simple, jobs homogènes, priorité « premier arrivé ».',
    limites: 'Ignore les durées et l’urgence ; peut allonger le makespan.',
  ),
  FicheRegle(
    code: 'LIFO',
    nomComplet: 'Last In, First Out',
    resume: 'Priorité au dernier job arrivé (pile).',
    favorableQuand: 'Peu courant en production ; utile pour tester la sensibilité au classement.',
    limites: 'Souvent moins bon en makespan que FIFO ou SPT.',
  ),
  FicheRegle(
    code: 'SPT',
    nomComplet: 'Shortest Processing Time',
    resume: 'Privilégie les opérations (ou jobs) les plus courtes en premier.',
    favorableQuand: 'Réduire le temps moyen d’écoulement ; beaucoup de petites opérations.',
    limites: 'Peut retarder les longues opérations (starvation).',
  ),
  FicheRegle(
    code: 'LPT',
    nomComplet: 'Longest Processing Time',
    resume: 'Traite d’abord les opérations les plus longues.',
    favorableQuand: 'Dégager tôt les goulots évidents ; jobs très déséquilibrés.',
    limites: 'Moins bon si toutes les durées sont proches.',
  ),
  FicheRegle(
    code: 'MWKR',
    nomComplet: 'Most Work Remaining',
    resume: 'Priorité au job ayant le plus de travail restant (durée cumulée).',
    favorableQuand: 'FJSP avec plusieurs opérations par job ; équilibrer la charge.',
    limites: 'Calcul plus « global » ; sensible aux estimations de durée.',
  ),
  FicheRegle(
    code: 'LWKR',
    nomComplet: 'Least Work Remaining',
    resume: 'Priorité au job ayant le moins de travail restant.',
    favorableQuand: 'Finir rapidement les jobs presque terminés.',
    limites: 'Peut négliger les jobs lourds au début.',
  ),
  FicheRegle(
    code: 'MOPNR',
    nomComplet: 'Most Operations Remaining',
    resume: 'Priorité au job avec le plus d’opérations encore à faire.',
    favorableQuand: 'Nombre d’étapes variable ; éviter de bloquer les jobs longs en gamme.',
    limites: 'N’utilise pas les durées réelles, seulement le nombre d’opérations.',
  ),
  FicheRegle(
    code: 'EDD',
    nomComplet: 'Earliest Due Date',
    resume: 'Traite en priorité les jobs avec la date limite la plus proche.',
    favorableQuand: 'Dates de livraison différentes ; retard client critique.',
    limites: 'Nécessite des dates dues réalistes (sinon équivalent à FIFO).',
  ),
  FicheRegle(
    code: 'RANDOM',
    nomComplet: 'Aléatoire (référence)',
    resume: 'Choix pseudo-aléatoire pour départager ; sert de baseline.',
    favorableQuand: 'Comparaison pédagogique : « mieux que le hasard ? »',
    limites: 'Non reproductible métier à métier (seed fixe dans l’app pour la démo).',
  ),
];
