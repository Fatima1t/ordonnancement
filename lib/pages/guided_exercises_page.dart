import 'package:flutter/material.dart';

import '../data/guided_exercises.dart';
import '../navigation/comparaison_navigation.dart';
import '../pages/objectif_planification.dart';
import '../theme/app_theme.dart';
import '../widgets/about_app.dart';
import 'home.dart';

/// Liste des TP avec consignes ; lance la saisie verrouillée.
class GuidedExercisesPage extends StatelessWidget {
  const GuidedExercisesPage({super.key});

  ObjectifPlanification _objectifPour(String recommande) {
    final r = recommande.toLowerCase();
    if (r.contains('temps')) return ObjectifPlanification.temps;
    if (r.contains('énergie') || r.contains('energie')) return ObjectifPlanification.energie;
    return ObjectifPlanification.equilibre;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercices guidés (TP)'),
        actions: appBarActionsWithAbout(const []),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Données verrouillées : vous ne modifiez pas l’atelier, seulement les importances et le classement.',
            style: TextStyle(color: AppPalette.slate600, height: 1.45),
          ),
          const SizedBox(height: 16),
          ...exercicesGuides.map((ex) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppPalette.teal50,
                          foregroundColor: AppPalette.teal600,
                          child: Text('${exercicesGuides.indexOf(ex) + 1}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.titre,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                              ),
                              Text(
                                '${ex.dureeEstimee} · Mode : ${ex.objectifRecommande}',
                                style: const TextStyle(fontSize: 12, color: AppPalette.slate500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...ex.consignes.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                            Expanded(child: Text(c, style: const TextStyle(height: 1.4))),
                          ],
                        ),
                      ),
                    ),
                    if (ex.etapes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Étapes suggérées', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                      ...ex.etapes.map(
                        (e) => Text('  → $e', style: const TextStyle(fontSize: 12, color: AppPalette.slate600)),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        final objectif = _objectifPour(ex.objectifRecommande);
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            settings: const RouteSettings(name: ComparaisonNavigation.routeSaisie),
                            builder: (_) => HomePage(
                              objectifComparaison: objectif,
                              guidedExercise: ex,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_lesson_rounded),
                      label: const Text('Démarrer l’exercice'),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
