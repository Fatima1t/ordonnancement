import 'package:flutter/material.dart';

import '../navigation/comparaison_navigation.dart';
import '../theme/app_theme.dart';
import '../documentation/mode_documentation.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'comparison_rules_choice_page.dart';
import 'comparison_sort.dart';
import 'objectif_planification.dart';

/// Classements côte à côte : Temps / Équilibre / Énergie (poids par défaut).
class ComparisonThreeModesPage extends StatelessWidget {
  const ComparisonThreeModesPage({
    super.key,
    required this.data,
  });

  final Map<String, dynamic> data;

  static const List<ObjectifPlanification> _modes = [
    ObjectifPlanification.temps,
    ObjectifPlanification.equilibre,
    ObjectifPlanification.energie,
  ];

  @override
  Widget build(BuildContext context) {
    final rows = lireLignesComparaison(data);
    final docComparaison = contexteDocDepuisComparaison(rows: rows);

    return Scaffold(
      appBar: AppBar(
        title: const AppBarModeTitle(
          pageTitle: 'Comparaison',
          modeLabel: 'Temps · Équilibre · Énergie',
          accentColor: AppPalette.slate800,
        ),
        actions: [
          AppAboutButton(
            cible: DocumentationCible.troisModes,
            comparaison: docComparaison,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._modes.map((mode) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _carteMode(context, rows, mode),
              )),
          if (rows.length >= 2) ...[
            Text('Synthèse des rangs', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _tableauRangs(rows),
          ],
        ],
      ),
    );
  }

  Widget _carteMode(
    BuildContext context,
    List<Map<String, dynamic>> rows,
    ObjectifPlanification objectif,
  ) {
    final style = _styleMode(context, objectif);
    final poids = poidsParDefautPourObjectif(objectif);
    final classement = trierComparaisonPourObjectif(
      rows,
      objectif,
      poidsTemps: poids.temps,
      poidsEnergie: poids.energie,
      poidsPic: poids.pic,
    );
    final top = classement.take(5).toList();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: style.couleur.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: style.couleur.withValues(alpha: 0.15),
                  foregroundColor: style.couleur,
                  radius: 22,
                  child: Icon(style.icone, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(style.titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(
                        style.sousTitre,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (top.isEmpty)
              const Text('Aucune règle dans la comparaison.')
            else
              ...List.generate(top.length, (i) {
                final r = top[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      _pastilleRang(i + 1, i == 0, style.couleur),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${r['nom']}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: i == 0 ? style.couleur : null,
                              ),
                            ),
                            Text(
                              '${r['makespan']} min · ${r['energie']} kWh · pic ${r['parallelisme_max'] ?? '—'}',
                              style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            if (classement.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+ ${classement.length - 5} autre(s) règle(s)',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => _ouvrirResultats(context, objectif, poids),
                  child: const Text('Classement complet'),
                ),
                TextButton(
                  onPressed: () => _ouvrirPoids(context, objectif),
                  child: const Text('Ajuster les importances'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pastilleRang(int rang, bool premier, Color couleur) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: premier ? couleur : AppPalette.slate900,
      foregroundColor: Colors.white,
      child: Text('$rang', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _tableauRangs(List<Map<String, dynamic>> rows) {
    final rangsParMode = <ObjectifPlanification, Map<String, int>>{};
    for (final mode in _modes) {
      final p = poidsParDefautPourObjectif(mode);
      final ordre = trierComparaisonPourObjectif(
        rows,
        mode,
        poidsTemps: p.temps,
        poidsEnergie: p.energie,
        poidsPic: p.pic,
      );
      final map = <String, int>{};
      for (var i = 0; i < ordre.length; i++) {
        map['${ordre[i]['nom']}'] = i + 1;
      }
      rangsParMode[mode] = map;
    }

    final noms = rows.map((r) => '${r['nom']}').toSet().toList()..sort();

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: DataTable(
          headingRowHeight: 40,
          dataRowMinHeight: 36,
          columns: const [
            DataColumn(label: Text('Règle', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Temps', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Équilibre', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Énergie', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: noms.map((nom) {
            final rt = rangsParMode[ObjectifPlanification.temps]![nom]!;
            final re = rangsParMode[ObjectifPlanification.equilibre]![nom]!;
            final ren = rangsParMode[ObjectifPlanification.energie]![nom]!;
            final diff = rt != re || re != ren;
            return DataRow(
              cells: [
                DataCell(Text(nom, style: TextStyle(fontWeight: diff ? FontWeight.w600 : FontWeight.normal))),
                DataCell(_celluleRang(rt, rt == 1)),
                DataCell(_celluleRang(re, re == 1)),
                DataCell(_celluleRang(ren, ren == 1)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _celluleRang(int rang, bool premier) {
    return Text(
      '$rang',
      style: TextStyle(
        fontWeight: premier ? FontWeight.bold : FontWeight.normal,
        color: premier ? AppPalette.emerald600 : null,
      ),
    );
  }

  void _ouvrirPoids(BuildContext context, ObjectifPlanification objectif) {
    ComparaisonNavigation.ouvrirCalcul(context, data: data, objectif: objectif);
  }

  void _ouvrirResultats(
    BuildContext context,
    ObjectifPlanification objectif,
    ({double temps, double energie, double pic}) poids,
  ) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ComparisonRulesChoicePage(
          data: data,
          objectif: objectif,
          poidsTemps: poids.temps,
          poidsEnergie: poids.energie,
          poidsPic: poids.pic,
        ),
      ),
    );
  }

  _StyleMode _styleMode(BuildContext context, ObjectifPlanification objectif) {
    final extras = context.appColors;
    switch (objectif) {
      case ObjectifPlanification.temps:
        return _StyleMode(
          titre: 'Temps minimal',
          sousTitre: 'Classement orienté délai',
          icone: Icons.schedule_rounded,
          couleur: extras.modeTemps,
        );
      case ObjectifPlanification.equilibre:
        return _StyleMode(
          titre: 'Équilibre',
          sousTitre: 'Temps, énergie et pic',
          icone: Icons.balance_rounded,
          couleur: extras.modeEquilibre,
        );
      case ObjectifPlanification.energie:
        return _StyleMode(
          titre: 'Moins d’énergie',
          sousTitre: 'Classement orienté consommation',
          icone: Icons.eco_rounded,
          couleur: extras.modeEnergie,
        );
    }
  }
}

class _StyleMode {
  _StyleMode({
    required this.titre,
    required this.sousTitre,
    required this.icone,
    required this.couleur,
  });

  final String titre;
  final String sousTitre;
  final IconData icone;
  final Color couleur;
}
