import 'package:flutter/material.dart';

import '../navigation/comparaison_navigation.dart';
import '../onboarding/guide_onboarding.dart';
import '../theme/app_theme.dart';
import '../documentation/mode_documentation.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'history_page.dart';
import 'objectif_planification.dart';
import 'outils_pedagogiques_page.dart';

/// Étape 1 — première page de l’application : choix du mode (sans les 3 modes).
class ComparisonModePage extends StatefulWidget {
  const ComparisonModePage({super.key});

  static const String historyKey = 'ordonnancement_history_v1';

  @override
  State<ComparisonModePage> createState() => _ComparisonModePageState();
}

class _ComparisonModePageState extends State<ComparisonModePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GuideOnboarding.afficherSiPremierLancement(context);
    });
  }

  void _ouvrirSaisie(BuildContext context, ObjectifPlanification objectif) {
    Navigator.push<void>(
      context,
      ComparaisonNavigation.routeVersSaisie(objectif: objectif),
    );
  }

  Future<void> _openHistory(BuildContext context) async {
    final action = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => const HistoryPage(historyKey: ComparisonModePage.historyKey),
      ),
    );
    if (action == null || !context.mounted) return;
    final type = action['type']?.toString();
    if (type != 'load_params') return;
    final rawEntry = action['entry'];
    if (rawEntry is! Map || !context.mounted) return;
    Navigator.push<void>(
      context,
      ComparaisonNavigation.routeVersSaisie(
        objectif: ObjectifPlanification.equilibre,
        historyEntryToLoad: Map<String, dynamic>.from(rawEntry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final extras = context.appColors;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppAboutButton(cible: DocumentationCible.choixMode),
        title: const Text('Choisir un mode'),
        actions: [
          IconButton(
            tooltip: 'Outils, TP, fiche règles, réglages',
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(builder: (_) => const OutilsPedagogiquesPage()),
            ),
            icon: const Icon(Icons.grid_view_rounded),
          ),
          IconButton(
            tooltip: 'Historique',
            onPressed: () => _openHistory(context),
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Quel objectif pour classer les règles ?', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 24),
          AppModeTile(
            title: 'Temps minimal',
            subtitle: 'Favorise les règles qui terminent le plus tôt',
            icon: Icons.schedule_rounded,
            color: extras.modeTemps,
            onTap: () => _ouvrirSaisie(context, ObjectifPlanification.temps),
          ),
          const SizedBox(height: 12),
          AppModeTile(
            title: 'Équilibre',
            subtitle: 'Temps, énergie et pic de charge',
            icon: Icons.balance_rounded,
            color: extras.modeEquilibre,
            onTap: () => _ouvrirSaisie(context, ObjectifPlanification.equilibre),
          ),
          const SizedBox(height: 12),
          AppModeTile(
            title: 'Moins d’énergie',
            subtitle: 'Favorise les règles les plus économes',
            icon: Icons.eco_rounded,
            color: extras.modeEnergie,
            onTap: () => _ouvrirSaisie(context, ObjectifPlanification.energie),
          ),
        ],
      ),
    );
  }
}
