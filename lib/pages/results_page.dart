import 'package:flutter/material.dart';

import '../navigation/comparaison_navigation.dart';
import '../theme/app_theme.dart';
import '../documentation/mode_documentation.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'audit_page.dart';
import 'indicateur_consommation_energie.dart';
import 'rapport_regle_export.dart';
import 'comparison_sort.dart';
import 'objectif_planification.dart';
num? _enNombre(Object? v) {
  if (v is num) return v;
  return num.tryParse('$v');
}

class ResultsPage extends StatelessWidget {
  const ResultsPage({
    super.key,
    required this.data,
    this.objectif = ObjectifPlanification.equilibre,
    this.fluxComparaison,
  });

  final Map<String, dynamic> data;
  final ObjectifPlanification objectif;
  final ContexteFluxComparaison? fluxComparaison;

  @override
  Widget build(BuildContext context) {
    final audit = (data['audit'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final gantt = (data['gantt'] as List<dynamic>?) ?? const <dynamic>[];
    final regle = data['regle']?.toString() ?? '—';
    final pic = data['parallelisme_max'];
    final makespan = data['makespan'];
    final energieKwh =
        (audit['total_energy_kwh'] as num?)?.toDouble() ??
        (data['energie'] as num?)?.toDouble() ??
        0.0;
    final request = (data['request_payload'] as Map?)?.cast<String, dynamic>() ??
        (fluxComparaison?.data['request_payload'] as Map?)?.cast<String, dynamic>();
    final nbMachines = (request?['nb_machines'] as num?)?.toInt();
    double? energieMinRef;
    double? energieMaxRef;
    if (fluxComparaison != null) {
      final lignes = lireLignesComparaison(fluxComparaison!.data);
      if (lignes.isNotEmpty) {
        final vals = lignes.map((r) => lireMetriqueComparaison(r, 'energie')).toList();
        energieMinRef = vals.reduce((a, b) => a < b ? a : b);
        energieMaxRef = vals.reduce((a, b) => a > b ? a : b);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Règle $regle'),
        actions: appBarActionsWithAbout(
          about: const AppAboutButton(cible: DocumentationCible.resultatRegle),
          [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (fmt) {
              final auditMap = (data['audit'] as Map<String, dynamic>?) ?? <String, dynamic>{};
              final ganttList = (data['gantt'] as List<dynamic>?) ?? const <dynamic>[];
              RapportRegleExport.exporter(
                context,
                format: fmt,
                regle: regle,
                audit: auditMap,
                gantt: ganttList,
                makespan: _enNombre(makespan),
                energie: energieKwh,
                pic: _enNombre(pic),
                modeLibelle: fluxComparaison?.objectif.libelleCourt,
                poidsTemps: fluxComparaison?.poidsTemps.round(),
                poidsEnergie: fluxComparaison?.poidsEnergie.round(),
                poidsPic: fluxComparaison?.poidsPic.round(),
              );
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'csv', child: Text('Rapport CSV')),
              PopupMenuItem(value: 'xlsx', child: Text('Rapport Excel')),
              PopupMenuItem(value: 'pdf', child: Text('Rapport PDF')),
            ],
          ),
        ]),
      ),
      floatingActionButton: fluxComparaison == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => ComparaisonNavigation.retourSaisie(
                context,
                objectif: fluxComparaison!.objectif,
              ),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Retour aux données'),
            ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, fluxComparaison == null ? 24 : 88),
        children: [
          _enteteRegle(context, regle),
          const SizedBox(height: 16),
          _grilleKpi(context, makespan, energieKwh, pic),
          const SizedBox(height: 16),
          AppSectionCard(
            title: 'Énergie',
            icon: Icons.bolt_rounded,
            child: IndicateurConsommationEnergie(
              kwh: energieKwh,
              nbMachines: nbMachines,
              energieMinReferentiel: energieMinRef,
              energieMaxReferentiel: energieMaxRef,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AuditPage(
                    audit: audit,
                    gantt: gantt,
                    fluxComparaison: fluxComparaison,
                    nomRegle: regle,
                    makespan: _enNombre(makespan),
                    energieKwh: energieKwh,
                    picParalleisme: _enNombre(pic),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Audit détaillé et Gantt'),
          ),
        ],
      ),
    );
  }

  Widget _enteteRegle(BuildContext context, String regle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [context.appColors.heroGradientStart, context.appColors.heroGradientEnd],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppPalette.amber500,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              regle.toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppPalette.slate950,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Résultat de simulation',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'Objectif lecture : ${objectif.libelleCourt}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _grilleKpi(BuildContext context, Object? makespan, double energieKwh, Object? pic) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(child: _kpiCard(Icons.schedule_rounded, 'Makespan', '$makespan min', colors.modeTemps)),
        const SizedBox(width: 10),
        Expanded(
          child: _kpiCard(Icons.bolt_rounded, 'Énergie', '${energieKwh.toStringAsFixed(2)} kWh', AppPalette.teal600),
        ),
        if (pic != null) ...[
          const SizedBox(width: 10),
          Expanded(child: _kpiCard(Icons.layers_rounded, 'Pic', '$pic', colors.modeEquilibre)),
        ],
      ],
    );
  }

  Widget _kpiCard(IconData icon, String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: accent),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11, color: AppPalette.slate500)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ],
      ),
    );
  }

}
