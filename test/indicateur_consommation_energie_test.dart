import 'package:flutter_test/flutter_test.dart';
import 'package:ordonnacement/pages/indicateur_consommation_energie.dart';

void main() {
  test('10 machines : seuils totaux ×10 (plus tout rouge à 180 kWh)', () {
    final s = IndicateurConsommationEnergie.calculerSeuils(nbMachines: 10);
    expect(s.vert, 240.0);
    expect(s.orange, 320.0);
    expect(s.refMax, 400.0);
    expect(180.0 <= s.vert, isTrue);
  });

  test('comparaison : seuils relatifs min/max', () {
    final s = IndicateurConsommationEnergie.calculerSeuils(
      energieMin: 100,
      energieMax: 200,
    );
    expect(s.relatifComparaison, isTrue);
    expect(s.vert, closeTo(133, 0.01));
    expect(s.orange, closeTo(166, 0.01));
    expect(s.refMax, 200.0);
  });
}
