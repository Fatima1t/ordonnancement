import 'package:flutter/material.dart';

import '../pages/comparison_weights_page.dart';
import '../pages/home.dart';
import '../pages/objectif_planification.dart';

/// Données pour revenir à la saisie atelier depuis le classement ou le détail d’une règle.
class ContexteFluxComparaison {
  const ContexteFluxComparaison({
    required this.data,
    required this.objectif,
    required this.poidsTemps,
    required this.poidsEnergie,
    required this.poidsPic,
  });

  final Map<String, dynamic> data;
  final ObjectifPlanification objectif;
  final double poidsTemps;
  final double poidsEnergie;
  final double poidsPic;
}

/// Navigation comparaison : saisie jobs/machines, calcul (importances), classement.
abstract final class ComparaisonNavigation {
  static const String routeSaisie = 'comparaison_saisie';
  static const String routeCalcul = 'comparaison_calcul';

  static Route<void> routeVersSaisie({
    ObjectifPlanification? objectif,
    Map<String, dynamic>? historyEntryToLoad,
  }) {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: routeSaisie),
      builder: (_) => HomePage(
        objectifComparaison: objectif,
        historyEntryToLoad: historyEntryToLoad,
      ),
    );
  }

  static Route<void> routeVersCalcul({
    required Map<String, dynamic> data,
    required ObjectifPlanification objectif,
    double? poidsTemps,
    double? poidsEnergie,
    double? poidsPic,
  }) {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: routeCalcul),
      builder: (_) => ComparisonWeightsPage(
        data: data,
        objectif: objectif,
        poidsTempsInit: poidsTemps,
        poidsEnergieInit: poidsEnergie,
        poidsPicInit: poidsPic,
      ),
    );
  }

  static void ouvrirCalcul(
    BuildContext context, {
    required Map<String, dynamic> data,
    required ObjectifPlanification objectif,
    double? poidsTemps,
    double? poidsEnergie,
    double? poidsPic,
  }) {
    Navigator.push<void>(
      context,
      routeVersCalcul(
        data: data,
        objectif: objectif,
        poidsTemps: poidsTemps,
        poidsEnergie: poidsEnergie,
        poidsPic: poidsPic,
      ),
    );
  }

  /// Revient à la page saisie (jobs, machines). La recrée si elle n’est pas dans la pile.
  static void retourSaisie(
    BuildContext context, {
    ObjectifPlanification? objectif,
  }) {
    var trouve = false;
    Navigator.popUntil(context, (route) {
      if (route.settings.name == routeSaisie) {
        trouve = true;
        return true;
      }
      if (route.isFirst) return true;
      return false;
    });
    if (!trouve && objectif != null) {
      Navigator.push<void>(context, routeVersSaisie(objectif: objectif));
    }
  }
}
