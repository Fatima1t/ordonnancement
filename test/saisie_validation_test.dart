import 'package:flutter_test/flutter_test.dart';
import 'package:ordonnacement/pages/saisie_validation.dart';

void main() {
  test('spécialité avec opération 9 invalide si seulement 3 opérations', () {
    final err = SaisieValidation.erreurSpecialitesMachine(
      '0,1,9',
      nbOperations: 3,
      indexMachine: 0,
    );
    expect(err, isNotNull);
    expect(err, contains('9'));
    expect(err, contains('0 à 2'));
  });

  test('spécialité valide dans la plage', () {
    expect(
      SaisieValidation.erreurSpecialitesMachine('0,1,2', nbOperations: 5, indexMachine: 1),
      isNull,
    );
  });
}
