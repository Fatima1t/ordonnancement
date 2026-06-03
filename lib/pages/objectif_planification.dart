import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Arbitrage souhaité entre délais et consommation (classement des règles + aide à la lecture).
enum ObjectifPlanification {
  /// Finir au plus vite (makespan minimal) — souvent plus de charge en parallèle.
  temps,

  /// Compromis entre durée totale, énergie calendrier et pic de parallélisme.
  equilibre,

  /// Réduire l’énergie calendrier (kWh) même si le planning s’étire un peu.
  energie,
}

extension ObjectifPlanificationX on ObjectifPlanification {
  String get libelleCourt {
    switch (this) {
      case ObjectifPlanification.temps:
        return 'Peu de temps';
      case ObjectifPlanification.equilibre:
        return 'Équilibre';
      case ObjectifPlanification.energie:
        return 'Moins d’énergie';
    }
  }

  String get description {
    switch (this) {
      case ObjectifPlanification.temps:
        return 'Le classement favorise les règles qui terminent le plus tôt. Vous pouvez affiner l’importance de chaque critère (0 à 5).';
      case ObjectifPlanification.equilibre:
        return 'Le classement tient compte du temps, de l’énergie et du pic de charge. '
            'Attribuez une importance de 0 à 5 à chaque critère (5 = très important).';
      case ObjectifPlanification.energie:
        return 'Le classement favorise les règles les plus économes. Vous pouvez affiner l’importance de chaque critère (0 à 5).';
    }
  }

  /// Couleur d’accent UI pour ce mode.
  Color couleurAccent(BuildContext context) {
    final extras = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    switch (this) {
      case ObjectifPlanification.temps:
        return extras.modeTemps;
      case ObjectifPlanification.equilibre:
        return extras.modeEquilibre;
      case ObjectifPlanification.energie:
        return extras.modeEnergie;
    }
  }

}
