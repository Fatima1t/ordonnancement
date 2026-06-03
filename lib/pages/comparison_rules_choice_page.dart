import 'package:flutter/material.dart';

import '../documentation/mode_documentation.dart';
import '../theme/app_theme.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'comparison_page.dart';
import 'comparison_sort.dart';
import 'objectif_planification.dart';
import 'regles_comparaison.dart';

enum _ModeTableau { toutes, selection }

/// Choix : tableau comparatif avec toutes les règles ou sélection manuelle.
class ComparisonRulesChoicePage extends StatefulWidget {
  const ComparisonRulesChoicePage({
    super.key,
    required this.data,
    required this.objectif,
    required this.poidsTemps,
    required this.poidsEnergie,
    required this.poidsPic,
    this.reglesInitiales,
  });

  final Map<String, dynamic> data;
  final ObjectifPlanification objectif;
  final double poidsTemps;
  final double poidsEnergie;
  final double poidsPic;

  /// Préremplissage si l’utilisateur revient modifier son choix.
  final Set<String>? reglesInitiales;

  @override
  State<ComparisonRulesChoicePage> createState() => _ComparisonRulesChoicePageState();
}

class _ComparisonRulesChoicePageState extends State<ComparisonRulesChoicePage> {
  late final List<String> _nomsDisponibles;
  late _ModeTableau _mode;
  late Set<String> _selection;

  @override
  void initState() {
    super.initState();
    _nomsDisponibles = nomsReglesDansComparaison(lireLignesComparaison(widget.data));
    final init = widget.reglesInitiales;
    if (init != null && init.length < _nomsDisponibles.length) {
      _mode = _ModeTableau.selection;
      _selection = init.map((s) => s.toUpperCase()).toSet();
    } else {
      _mode = _ModeTableau.toutes;
      _selection = _nomsDisponibles.toSet();
    }
  }

  Set<String> get _reglesPourClassement {
    if (_mode == _ModeTableau.toutes) {
      return _nomsDisponibles.toSet();
    }
    return _selection;
  }

  void _continuer() {
    final regles = _reglesPourClassement;
    if (regles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionnez au moins une règle.')),
      );
      return;
    }
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'comparaison_classement'),
        builder: (_) => ComparisonResultsPage(
          data: widget.data,
          objectif: widget.objectif,
          poidsTemps: widget.poidsTemps,
          poidsEnergie: widget.poidsEnergie,
          poidsPic: widget.poidsPic,
          reglesActivesInitiales: regles,
        ),
      ),
    );
  }

  void _basculerRegle(String nom, bool active) {
    setState(() {
      if (active) {
        _selection.add(nom);
      } else if (_selection.length > 1) {
        _selection.remove(nom);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.objectif.couleurAccent(context);
    final rows = lireLignesComparaison(widget.data);
    final doc = contexteDocDepuisComparaison(rows: rows);

    return Scaffold(
      appBar: AppBar(
        title: AppBarModeTitle(
          pageTitle: 'Tableau comparatif',
          modeLabel: widget.objectif.libelleCourt,
          accentColor: accent,
        ),
        actions: [
          AppAboutButton(
            cible: DocumentationCible.classement,
            objectif: widget.objectif,
            comparaison: doc,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Quelles règles afficher dans le tableau ?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Les ${_nomsDisponibles.length} algorithmes ont déjà été simulés. '
            'Choisissez si le classement les inclut tous ou seulement ceux que vous cochez.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.slate600),
          ),
          const SizedBox(height: 20),
          _optionCarte(
            accent: accent,
            titre: 'Toutes les règles',
            sousTitre: 'Tableau complet (${_nomsDisponibles.length} algorithmes)',
            icone: Icons.grid_on_rounded,
            selectionne: _mode == _ModeTableau.toutes,
            onTap: () => setState(() => _mode = _ModeTableau.toutes),
          ),
          const SizedBox(height: 12),
          _optionCarte(
            accent: accent,
            titre: 'Sélection personnalisée',
            sousTitre: 'Choisir les algorithmes à comparer',
            icone: Icons.checklist_rounded,
            selectionne: _mode == _ModeTableau.selection,
            onTap: () => setState(() {
              _mode = _ModeTableau.selection;
              if (_selection.isEmpty) {
                _selection = _nomsDisponibles.toSet();
              }
            }),
          ),
          if (_mode == _ModeTableau.selection) ...[
            const SizedBox(height: 16),
            AppSectionCard(
              title: 'Cocher les règles',
              icon: Icons.tune_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _nomsDisponibles.map((nom) {
                      final actif = _selection.contains(nom);
                      return FilterChip(
                        label: Text(nom),
                        selected: actif,
                        onSelected: (v) => _basculerRegle(nom, v),
                        selectedColor: accent.withValues(alpha: 0.25),
                        checkmarkColor: accent,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => setState(() => _selection = _nomsDisponibles.toSet()),
                        child: const Text('Tout cocher'),
                      ),
                      TextButton(
                        onPressed: _nomsDisponibles.length <= 1
                            ? null
                            : () => setState(() => _selection = {_nomsDisponibles.first}),
                        child: const Text('Tout décocher sauf un'),
                      ),
                    ],
                  ),
                  Text(
                    '${_selection.length} règle(s) sélectionnée(s)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppPalette.slate600),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: _continuer,
            icon: const Icon(Icons.table_chart_rounded),
            label: const Text('Afficher le tableau comparatif'),
          ),
        ],
      ),
    );
  }

  Widget _optionCarte({
    required Color accent,
    required String titre,
    required String sousTitre,
    required IconData icone,
    required bool selectionne,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selectionne ? accent.withValues(alpha: 0.08) : AppPalette.slate50,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selectionne ? accent : AppPalette.slate200,
              width: selectionne ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selectionne ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selectionne ? accent : AppPalette.slate500,
              ),
              const SizedBox(width: 12),
              Icon(icone, color: accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(
                      sousTitre,
                      style: const TextStyle(fontSize: 13, color: AppPalette.slate600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
