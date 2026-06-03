import 'package:flutter_test/flutter_test.dart';
import 'package:ordonnacement/pages/comparison_sort.dart';
import 'package:ordonnacement/pages/objectif_planification.dart';

void main() {
  /// Exemple polycopié : FIFO 80/120/3, SPT 60/100/4, LPT 70/90/5
  final rowsCours = [
    {'nom': 'FIFO', 'makespan': 80, 'energie': 120, 'parallelisme_max': 3},
    {'nom': 'SPT', 'makespan': 60, 'energie': 100, 'parallelisme_max': 4},
    {'nom': 'LPT', 'makespan': 70, 'energie': 90, 'parallelisme_max': 5},
  ];

  final rowsNum = [
    {'nom': 'FIFO', 'makespan': 100, 'energie': 50, 'parallelisme_max': 3},
    {'nom': 'SPT', 'makespan': 80, 'energie': 70, 'parallelisme_max': 4},
    {'nom': 'LPT', 'makespan': 120, 'energie': 40, 'parallelisme_max': 2},
  ];

  test('exemple cours : SPT 1er avec poids 3 / 5 / 2 (échelle 0-5)', () {
    final fifo = calculerDetailScore(
      rowsCours[0],
      rowsCours,
      poidsTemps: 3,
      poidsEnergie: 5,
      poidsPic: 2,
    );
    final spt = calculerDetailScore(
      rowsCours[1],
      rowsCours,
      poidsTemps: 3,
      poidsEnergie: 5,
      poidsPic: 2,
    );

    expect(fifo.total, closeTo(8.0, 0.05));
    expect(spt.total, closeTo(2.65, 0.05));
    expect(spt.total, lessThan(fifo.total));

    final ordre = trierComparaisonPourObjectif(
      rowsCours,
      ObjectifPlanification.energie,
      poidsTemps: 3,
      poidsEnergie: 5,
      poidsPic: 2,
    ).map((e) => e['nom']).toList();
    expect(ordre, ['SPT', 'LPT', 'FIFO']);
  });

  test('ordre change entre priorité temps et énergie (0-5)', () {
    final o1 = trierComparaisonPourObjectif(
      rowsNum,
      ObjectifPlanification.equilibre,
      poidsTemps: 5,
      poidsEnergie: 0,
      poidsPic: 0,
    ).map((e) => e['nom']).toList();

    final o2 = trierComparaisonPourObjectif(
      rowsNum,
      ObjectifPlanification.equilibre,
      poidsTemps: 0,
      poidsEnergie: 5,
      poidsPic: 0,
    ).map((e) => e['nom']).toList();

    expect(o1, isNot(equals(o2)));
    expect(o1.first, 'SPT');
    expect(o2.first, 'LPT');
  });

  test('normalisation min-max : meilleur temps = C1 à 0', () {
    final spt = calculerDetailScore(
      rowsCours[1],
      rowsCours,
      poidsTemps: 5,
      poidsEnergie: 0,
      poidsPic: 0,
    );
    expect(spt.normTemps, closeTo(0.0, 0.001));
  });

  test('poids par défaut mode énergie : 0 / 5 / 0', () {
    final p = poidsParDefautPourObjectif(ObjectifPlanification.energie);
    expect(p.temps, 0);
    expect(p.energie, 5);
    expect(p.pic, 0);
  });
}
