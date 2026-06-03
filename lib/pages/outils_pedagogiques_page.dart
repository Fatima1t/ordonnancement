import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'fiche_regles_page.dart';
import 'guided_exercises_page.dart';
import 'scenarios_page.dart';
import 'settings_page.dart';

/// Hub : scénarios, TP, fiche règles, réglages.
class OutilsPedagogiquesPage extends StatelessWidget {
  const OutilsPedagogiquesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Outils & TP'),
        actions: appBarActionsWithAbout(const []),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppModeTile(
            title: 'Mes scénarios',
            subtitle: 'Enregistrer et charger un atelier par nom',
            icon: Icons.bookmark_rounded,
            color: AppPalette.teal600,
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(builder: (_) => const ScenariosPage()),
            ),
          ),
          const SizedBox(height: 10),
          AppModeTile(
            title: 'Exercices guidés',
            subtitle: '3 TP verrouillés avec consignes',
            icon: Icons.school_rounded,
            color: AppPalette.amber500,
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(builder: (_) => const GuidedExercisesPage()),
            ),
          ),
          const SizedBox(height: 10),
          AppModeTile(
            title: 'Fiche mémo des règles',
            subtitle: 'FIFO, SPT, MWKR… quand les utiliser',
            icon: Icons.rule_rounded,
            color: const Color(0xFF2563EB),
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(builder: (_) => const FicheReglesPage()),
            ),
          ),
          const SizedBox(height: 10),
          AppModeTile(
            title: 'Réglages serveur',
            subtitle: 'URL, test connexion, délai',
            icon: Icons.settings_rounded,
            color: AppPalette.slate800,
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
    );
  }
}
