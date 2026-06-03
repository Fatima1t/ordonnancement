import 'package:flutter/material.dart';

/// Seuils par défaut calibrés pour un atelier de 5 machines (petit atelier).
const double _kwhVertParMachine = 24.0;
const double _kwhOrangeParMachine = 32.0;
const double _kwhRefMaxParMachine = 40.0;

/// Barre et couleur d’énergie : seuils adaptés à l’atelier ou à la comparaison en cours.
class IndicateurConsommationEnergie extends StatelessWidget {
  const IndicateurConsommationEnergie({
    super.key,
    required this.kwh,
    this.nbMachines,
    this.energieMinReferentiel,
    this.energieMaxReferentiel,
    this.duration = const Duration(milliseconds: 2000),
  });

  final double kwh;
  /// Nombre de machines de l’atelier → seuils totaux = constante × nb machines.
  final int? nbMachines;
  /// Si fournis (comparaison de règles), couleur relative au min/max observés.
  final double? energieMinReferentiel;
  final double? energieMaxReferentiel;
  final Duration duration;

  static ({double vert, double orange, double refMax, bool relatifComparaison}) calculerSeuils({
    int? nbMachines,
    double? energieMin,
    double? energieMax,
  }) {
    if (energieMin != null &&
        energieMax != null &&
        energieMax > energieMin &&
        energieMin >= 0) {
      final range = energieMax - energieMin;
      return (
        vert: energieMin + range * 0.33,
        orange: energieMin + range * 0.66,
        refMax: energieMax,
        relatifComparaison: true,
      );
    }
    final m = (nbMachines ?? 5).clamp(1, 100);
    return (
      vert: _kwhVertParMachine * m,
      orange: _kwhOrangeParMachine * m,
      refMax: _kwhRefMaxParMachine * m,
      relatifComparaison: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final seuils = calculerSeuils(
      nbMachines: nbMachines,
      energieMin: energieMinReferentiel,
      energieMax: energieMaxReferentiel,
    );
    return TweenAnimationBuilder<double>(
      key: ValueKey<double>(kwh),
      tween: Tween<double>(begin: 0, end: kwh),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return _IndicateurEnergieCorps(
          kwh: value,
          nbMachines: nbMachines,
          seuilVertKwh: seuils.vert,
          seuilOrangeKwh: seuils.orange,
          referenceMaxKwh: seuils.refMax,
          relatifComparaison: seuils.relatifComparaison,
        );
      },
    );
  }
}

class _IndicateurEnergieCorps extends StatelessWidget {
  const _IndicateurEnergieCorps({
    required this.kwh,
    required this.seuilVertKwh,
    required this.seuilOrangeKwh,
    required this.referenceMaxKwh,
    required this.relatifComparaison,
    this.nbMachines,
  });

  final double kwh;
  final double seuilVertKwh;
  final double seuilOrangeKwh;
  final double referenceMaxKwh;
  final bool relatifComparaison;
  final int? nbMachines;

  @override
  Widget build(BuildContext context) {
    final ref = referenceMaxKwh <= 0 ? 1.0 : referenceMaxKwh;
    final ratio = (kwh / ref).clamp(0.0, 1.0);

    late final Color couleur;
    late final String libelle;
    if (kwh <= seuilVertKwh) {
      couleur = const Color(0xFF16A34A);
      libelle = relatifComparaison
          ? 'Bonne consommation (parmi les règles testées)'
          : 'Consommation normale';
    } else if (kwh <= seuilOrangeKwh) {
      couleur = const Color(0xFFEA580C);
      libelle = relatifComparaison
          ? 'Consommation moyenne (parmi les règles testées)'
          : 'Consommation un peu élevée';
    } else {
      couleur = const Color(0xFFDC2626);
      libelle = relatifComparaison
          ? 'Consommation élevée (parmi les règles testées)'
          : 'Consommation élevée pour cet atelier';
    }

    final m = nbMachines;
    final moyenneMachine = (m != null && m > 0) ? kwh / m : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt_outlined, size: 18, color: Color(0xFF6B7280)),
            const SizedBox(width: 6),
            Text(
              'Énergie totale (normal + idle)',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${kwh.toStringAsFixed(4)} kWh',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: couleur,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (moyenneMachine != null) ...[
          const SizedBox(height: 4),
          Text(
            'Moyenne : ${moyenneMachine.toStringAsFixed(4)} kWh / machine ($m machines)',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
          ),
        ],
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: kwh <= 0 ? 0 : ratio.clamp(0.03, 1.0),
            minHeight: 10,
            backgroundColor: const Color(0xFFE5E7EB),
            valueColor: AlwaysStoppedAnimation<Color>(couleur),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.circle, size: 10, color: couleur),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                libelle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: couleur,
                ),
              ),
            ),
          ],
        ),
        Text(
          relatifComparaison
              ? 'Référence : min–max des règles comparées (0–100 % de la barre)'
              : 'Référence : ${ref.toStringAsFixed(0)} kWh max '
                  '(${m ?? 5} machine${(m ?? 5) > 1 ? 's' : ''} × ${_kwhRefMaxParMachine.toStringAsFixed(0)} kWh)',
          style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF)),
        ),
      ],
    );
  }
}
