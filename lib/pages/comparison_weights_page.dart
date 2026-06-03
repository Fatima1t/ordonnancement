import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../documentation/mode_documentation.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'comparison_rules_choice_page.dart';
import 'comparison_sort.dart';
import 'objectif_planification.dart';

/// Page Calcul : importances (0 à 5) puis classement.
class ComparisonWeightsPage extends StatefulWidget {
  const ComparisonWeightsPage({
    super.key,
    required this.data,
    required this.objectif,
    this.poidsTempsInit,
    this.poidsEnergieInit,
    this.poidsPicInit,
  });

  final Map<String, dynamic> data;
  final ObjectifPlanification objectif;
  final double? poidsTempsInit;
  final double? poidsEnergieInit;
  final double? poidsPicInit;

  @override
  State<ComparisonWeightsPage> createState() => _ComparisonWeightsPageState();
}

class _ComparisonWeightsPageState extends State<ComparisonWeightsPage> {
  static const double _min = 0;
  static const double _max = 5;

  late double _wTemps;
  late double _wEnergie;
  late double _wPic;

  @override
  void initState() {
    super.initState();
    final p = poidsParDefautPourObjectif(widget.objectif);
    _wTemps = widget.poidsTempsInit ?? p.temps;
    _wEnergie = widget.poidsEnergieInit ?? p.energie;
    _wPic = widget.poidsPicInit ?? p.pic;
  }

  void _calculerClassement() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ComparisonRulesChoicePage(
          data: widget.data,
          objectif: widget.objectif,
          poidsTemps: _wTemps,
          poidsEnergie: _wEnergie,
          poidsPic: _wPic,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = lireLignesComparaison(widget.data);
    final messagePic = messagePicParallelismeIdentique(rows);
    final docComparaison = contexteDocDepuisComparaison(rows: rows);

    return Scaffold(
      appBar: AppBar(
        title: AppBarModeTitle(
          pageTitle: 'Calcul',
          modeLabel: widget.objectif.libelleCourt,
          accentColor: widget.objectif.couleurAccent(context),
        ),
        actions: [
          AppAboutButton(
            cible: DocumentationCible.poids,
            objectif: widget.objectif,
            comparaison: docComparaison,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppSectionCard(
            title: 'Importance des critères',
            icon: Icons.tune_rounded,
            child: Column(
              children: [
                _slider('Makespan (min)', _wTemps, (v) => setState(() => _wTemps = v)),
                _slider('Énergie (kWh)', _wEnergie, (v) => setState(() => _wEnergie = v)),
                _slider('Pic de parallélisme', _wPic, (v) => setState(() => _wPic = v)),
                if (messagePic != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      messagePic,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppPalette.slate600,
                            height: 1.4,
                          ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _calculerClassement,
            icon: const Icon(Icons.calculate_rounded),
            label: const Text('Continuer vers le tableau'),
          ),
        ],
      ),
    );
  }

  Widget _slider(
    String label,
    double valeur,
    ValueChanged<double> onChanged, {
    bool actif = true,
  }) {
    final v = valeur.clamp(_min, _max);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(
                actif ? '${v.round()} / ${_max.toInt()}' : '—',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Slider(
            value: actif ? v : 0,
            min: _min,
            max: _max,
            divisions: _max.toInt(),
            label: v.round().toString(),
            onChanged: actif ? onChanged : null,
          ),
        ],
      ),
    );
  }
}
