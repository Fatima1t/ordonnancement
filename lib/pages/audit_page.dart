import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../navigation/comparaison_navigation.dart';
import 'objectif_planification.dart';
import 'rapport_regle_export.dart';


abstract final class _AuditPalette {
  static const Color background = Color(0xFFF8FAFC);
  static const Color appBar = Color(0xFF0F172A);
  static const Color onAppBar = Colors.white;

  static const Color card = Color(0xFFFFFFFF);
  static const Color borderStrong = Color(0xFF99F6E4); // teal-200

  static const Color textPrimary = Color(0xFF134E4A); // teal-900
  static const Color textSecondary = Color(0xFF5B7C78); // teal grisé
  static const Color textMuted = Color(0xFF64748B); // slate-500

  static const Color barNormal = Color(0xFF0D9488); // teal-600
  static const Color barPeak = Color(0xFFBE123C); // rose-700
  static const Color barPeakLight = Color(0xFFE11D48); // rose-600

  static const Color kpiTint = Color(0xFFECFEFF); // cyan-50
  static const Color divider = Color(0xFFCCFBF1); // teal-100

  /// Couleurs des séries (camemberts, barres Gantt).
  static const List<Color> series = [
    Color(0xFF0D9488),
    Color(0xFF059669),
    Color(0xFFD97706),
    Color(0xFFDB2777),
    Color(0xFF7C3AED),
    Color(0xFF0284C7),
    Color(0xFF475569),
    Color(0xFFEA580C),
  ];
}

class AuditPage extends StatefulWidget {
  const AuditPage({
    super.key,
    required this.audit,
    required this.gantt,
    this.fluxComparaison,
    this.nomRegle,
    this.makespan,
    this.energieKwh,
    this.picParalleisme,
  });

  final Map<String, dynamic> audit;
  final List<dynamic> gantt;
  final ContexteFluxComparaison? fluxComparaison;
  final String? nomRegle;
  final num? makespan;
  final num? energieKwh;
  final num? picParalleisme;

  @override
  State<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends State<AuditPage> {
  int? _filterMachine;
  int? _filterJob;

  @override
  Widget build(BuildContext context) {
    final util = (widget.audit['machine_utilisation'] as List<dynamic>?) ?? [];//utilisation de chaque machine
    final energyRows = (widget.audit['energy_by_machine'] as List<dynamic>?) ?? [];//consommation de chaque machine
    final totalEnergy = (widget.audit['total_energy_kwh'] as num?)?.toDouble() ?? 0.0;//consommation totale
    final activeEnergy = (widget.audit['active_energy_kwh'] as num?)?.toDouble() ?? 0.0;//consommation active
    final idleEnergy = (widget.audit['idle_energy_kwh'] as num?)?.toDouble() ?? 0.0;//consommation idle
    final peakMachine = widget.audit['peak_machine_energy'] as Map<String, dynamic>?;//machine avec la consommation maximale

    return Theme(//thème de la page
      data: Theme.of(context).copyWith(
        cardTheme: CardThemeData(
          color: _AuditPalette.card,//couleur de la carte
          elevation: 0,//élévation de la carte
          surfaceTintColor: Colors.transparent,//couleur de la surface de la carte
          shape: RoundedRectangleBorder(//forme de la carte
            borderRadius: BorderRadius.circular(12),//rayon de la carte
            side: const BorderSide(color: _AuditPalette.borderStrong),//couleur de la bordure de la carte
          ),
        ),
      ),//thème de la page
      child: Scaffold(//scaffold de la page
        backgroundColor: _AuditPalette.background,//couleur de l'arrière-plan de la page
        appBar: AppBar(
          backgroundColor: _AuditPalette.appBar,//couleur de l'appbar de la page
          foregroundColor: _AuditPalette.onAppBar,//couleur du texte de l'appbar de la page
          elevation: 0,//élévation de l'appbar de la page
          title: Text(widget.nomRegle != null ? 'Audit · ${widget.nomRegle}' : 'Audit'),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Exporter le rapport',
              onSelected: (fmt) {
                final flux = widget.fluxComparaison;
                RapportRegleExport.exporter(
                  context,
                  format: fmt,
                  regle: widget.nomRegle ?? 'audit',
                  audit: widget.audit,
                  gantt: widget.gantt,
                  makespan: widget.makespan,
                  energie: widget.energieKwh,
                  pic: widget.picParalleisme,
                  modeLibelle: flux?.objectif.libelleCourt,
                  poidsTemps: flux?.poidsTemps.round(),
                  poidsEnergie: flux?.poidsEnergie.round(),
                  poidsPic: flux?.poidsPic.round(),
                );
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'csv', child: Text('Rapport CSV')),
                PopupMenuItem(value: 'xlsx', child: Text('Rapport Excel')),
                PopupMenuItem(value: 'pdf', child: Text('Rapport PDF')),
              ],
            ),
          ],
        ),
        floatingActionButton: widget.fluxComparaison == null
            ? null
            : FloatingActionButton.extended(
                onPressed: () => ComparaisonNavigation.retourSaisie(
                  context,
                  objectif: widget.fluxComparaison!.objectif,
                ),
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Retour aux données'),
              ),
        body: ListView(//liste de la page
          padding: EdgeInsets.fromLTRB(16, 16, 16, widget.fluxComparaison == null ? 16 : 88),
          children: [
            Wrap(//wrap de la liste de la page
              spacing: 12,//espace entre les éléments du wrap de la liste de la page
              runSpacing: 12,//espace entre les éléments du wrap de la liste de la page
              children: [
                _kpiBox('Flow moyen', '${widget.audit['avg_flow_time'] ?? 0} min'),//kpi box de la liste de la page
                _kpiBox('Retard moyen', '${widget.audit['avg_tardiness'] ?? 0} min'),//kpi box de la liste de la page
                _kpiBox('Charge totale', '${widget.audit['total_busy_time'] ?? 0} min'),//kpi box de la liste de la page
                _kpiBox('Énergie totale', '${totalEnergy.toStringAsFixed(3)} kWh'),//kpi box de la liste de la page
                _kpiBox('Énergie active', '${activeEnergy.toStringAsFixed(3)} kWh'),//kpi box de la liste de la page
                _kpiBox('Énergie idle', '${idleEnergy.toStringAsFixed(3)} kWh'),//kpi box de la liste de la page
              ],
            ),//wrap de la liste de la page
            const SizedBox(height: 12),
            _buildPieChartsRow(energyRows, util), // affichage des camemberts de la liste de la page
            const SizedBox(height: 12),
            _buildGanttCard(), // affichage du gantt de la liste de la page       
            const SizedBox(height: 12),
            _buildEnergyHistogramCard(energyRows, peakMachine), // affichage de l'histogramme de la liste de la page
          ],
        ),
      ),
    );
  }

  Widget _buildPieChartsRow(List<dynamic> energyRows, List<dynamic> utilRows) {
    return LayoutBuilder(//layout builder de la liste de la page
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth >= 900
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;//largeur de la carte de la liste de la page
        return Wrap(
          spacing: 12,//espace entre les éléments du wrap de la liste de la page
          runSpacing: 12,
          children: [
            SizedBox(//carte de la liste de la page
              width: cardWidth,
              child: _buildEnergyPieCard(energyRows),
            ),//carte de la liste de la page
            SizedBox(//carte de la liste de la page
              width: cardWidth,
              child: _buildOccupationPieCard(utilRows),
            ),//carte de la liste de la page
          ],
        );
      },//layout builder de la liste de la page
    );
  }

  Widget _buildEnergyPieCard(List<dynamic> rows) {
    final parsed = rows//conversion des données en liste d'objets
        .whereType<Map<String, dynamic>>()
        .map(
          (r) => _EnergySlice(
            machine: (r['machine'] as num?)?.toInt() ?? 0,
            energyKwh: (r['energy_kwh'] as num?)?.toDouble() ?? 0.0,
          ),
        )
        .toList();//conversion des données en liste d'objets
    final total = parsed.fold<double>(0.0, (s, e) => s + e.energyKwh);//calcul de la somme des énergies de la liste de la page

    return Card(//carte de la liste de la page
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(//colonne de la liste de la page                                                                                          
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Camembert - énergie totale (kWh) par machine',
              style: TextStyle(fontWeight: FontWeight.w700, color: _AuditPalette.textPrimary),
            ),
            const SizedBox(height: 10),
            if (total <= 0)
              const Text(
                'Aucune énergie calculée.',
                style: TextStyle(color: _AuditPalette.textMuted),
              )
            else
              Row(
                children: [
                  CustomPaint(
                    size: const Size(160, 160),
                    painter: _PieChartPainter(
                      slices: parsed,
                      colors: _AuditPalette.series,
                      donutColor: _AuditPalette.card,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: parsed.map((slice) {
                        final color = _AuditPalette.series[slice.machine % _AuditPalette.series.length];
                        final pct = total <= 0 ? 0.0 : (slice.energyKwh / total) * 100.0;//calcul du pourcentage de la consommation de la machine
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Container(width: 10, height: 10, color: color),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'M${slice.machine}: ${slice.energyKwh.toStringAsFixed(3)} kWh (${pct.toStringAsFixed(1)}%)',
                                  style: const TextStyle(fontSize: 12, color: _AuditPalette.textSecondary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOccupationPieCard(List<dynamic> rows) {
    final parsed = rows//conversion des données en liste d'objets
        .whereType<Map<String, dynamic>>()
        .map(
          (r) => _EnergySlice(
            machine: (r['machine'] as num?)?.toInt() ?? 0,
            energyKwh: (r['utilisation_pct'] as num?)?.toDouble() ?? 0.0,
          ),
        )
        .toList();//conversion des données en liste d'objets
    final total = parsed.fold<double>(0.0, (s, e) => s + e.energyKwh);//calcul de la somme des énergies de la liste de la page

    return Card(//carte de la liste de la page
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(//colonne de la liste de la page
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Camembert - taux d\'occupation par machine',
              style: TextStyle(fontWeight: FontWeight.w700, color: _AuditPalette.textPrimary),
            ),
            const SizedBox(height: 10),
            if (total <= 0)
              const Text(
                'Aucune occupation disponible.',
                style: TextStyle(color: _AuditPalette.textMuted),
              )
            else
              Row(
                children: [
                  CustomPaint(
                    size: const Size(160, 160),
                    painter: _PieChartPainter(
                      slices: parsed,
                      colors: _AuditPalette.series,
                      donutColor: _AuditPalette.card,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: parsed.map((slice) {
                        final color = _AuditPalette.series[slice.machine % _AuditPalette.series.length];
                        final pct = total <= 0 ? 0.0 : (slice.energyKwh / total) * 100.0;//calcul du pourcentage de la consommation de la machine
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Container(width: 10, height: 10, color: color),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'M${slice.machine}: ${slice.energyKwh.toStringAsFixed(2)}% (${pct.toStringAsFixed(1)}%)',
                                  style: const TextStyle(fontSize: 12, color: _AuditPalette.textSecondary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGanttCard() {
    final allBars = widget.gantt.whereType<Map<String, dynamic>>().toList();//conversion des données en liste d'objets
    final bars = allBars.where((bar) {//filtre des jobs
      final machine = (bar['machine'] as num?)?.toInt();
      final job = (bar['job'] as num?)?.toInt();
      if (_filterMachine != null && machine != _filterMachine) {
        return false;//filtre des jobs
      }
      if (_filterJob != null && job != _filterJob) {//filtre des jobs
        return false;
      }
      return true;//filtre des jobs
    }).toList();
    final machines = allBars//conversion des données en liste d'objets
        .map((b) => (b['machine'] as num?)?.toInt())
        .whereType<int>()
        .toSet()
        .toList()
      ..sort();//tri des machines
    final jobs = allBars 
        .map((b) => (b['job'] as num?)?.toInt())
        .whereType<int>()
        .toSet()
        .toList()
      ..sort();

    if (bars.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Diagramme de Gantt',
                style: TextStyle(fontWeight: FontWeight.w700, color: _AuditPalette.textPrimary),
              ),
              const SizedBox(height: 8),
              _buildGanttControls(machines, jobs),
              const SizedBox(height: 8),
              const Text(
                'Aucune barre à afficher avec ces filtres.',
                style: TextStyle(color: _AuditPalette.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    final maxEnd = bars.fold<double>(
      0.0,
      (mx, b) => math.max(mx, (b['end'] as num?)?.toDouble() ?? 0.0),
    );
    final byMachine = <int, List<Map<String, dynamic>>>{};
    for (final b in bars) {
      final m = (b['machine'] as num?)?.toInt() ?? 0;//conversion des données en liste d'objets
      byMachine.putIfAbsent(m, () => []).add(b);//ajout du job à la machine
    }
    final sortedMachines = byMachine.keys.toList()..sort();//tri des machines

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Diagramme de Gantt',
              style: TextStyle(fontWeight: FontWeight.w700, color: _AuditPalette.textPrimary),
            ),
            const SizedBox(height: 8),
            _buildGanttControls(machines, jobs),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 860,
                child: Column(
                  children: sortedMachines.map((machine) {
                    final rows = byMachine[machine]!..sort(
                        (a, b) => ((a['start'] as num?)?.toDouble() ?? 0.0).compareTo(
                              (b['start'] as num?)?.toDouble() ?? 0.0,
                            ),
                      );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 58,
                            child: Text(
                              'M$machine',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _AuditPalette.textPrimary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: SizedBox(
                              height: 30,
                              child: Stack(
                                children: rows.map((bar) {//map des jobs
                                  final start = (bar['start'] as num?)?.toDouble() ?? 0.0;//début du job
                                  final end = (bar['end'] as num?)?.toDouble() ?? 0.0;//fin du job
                                  final widthPct = maxEnd <= 0 ? 0.0 : ((end - start) / maxEnd);
                                  final leftPct = maxEnd <= 0 ? 0.0 : (start / maxEnd);//calcul du pourcentage de la largeur du job
                                  final laneWidth = 800.0;//largeur de la lane
                                  final left = leftPct * laneWidth;
                                  final width = math.max(4.0, widthPct * laneWidth);//largeur du job
                                  final job = (bar['job'] as num?)?.toInt() ?? 0;
                                  final color = _AuditPalette.series[job % _AuditPalette.series.length];//couleur du job
                                  final label = bar['label']?.toString() ?? 'J$job';//label du job
                                  return Positioned(
                                    left: left,
                                    top: 3,
                                    child: Tooltip(
                                      message:
                                          '$label\nMachine: M$machine\nDebut: ${start.toStringAsFixed(2)}\nFin: ${end.toStringAsFixed(2)}\nDuree: ${(end - start).toStringAsFixed(2)}',//message du tooltip
                                      child: Container(
                                        width: width,
                                        height: 24,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.82),//couleur du container
                                          borderRadius: BorderRadius.circular(4),//rayon de la bordure du container
                                        ),
                                        child: Text(
                                          label,//label du container
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,//couleur du texte du container     
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: _AuditPalette.divider),//diviseur de la liste de la page
            const SizedBox(height: 6),
            SizedBox(
              width: 860,//largeur de la liste de la page 
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (i) {
                  final ratio = i / 4;
                  final t = maxEnd * ratio;
                  return Text(
                    t.toStringAsFixed(2),
                    style: const TextStyle(fontSize: 11, color: _AuditPalette.textMuted),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGanttControls(List<int> machines, List<int> jobs) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<int?>(
          value: _filterMachine,
          hint: const Text('Machine'),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Toutes machines')),
            ...machines.map((m) => DropdownMenuItem<int?>(value: m, child: Text('M$m'))),
          ],
          onChanged: (v) => setState(() => _filterMachine = v),
        ),
        DropdownButton<int?>(
          value: _filterJob,
          hint: const Text('Job'),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Tous jobs')),
            ...jobs.map((j) => DropdownMenuItem<int?>(value: j, child: Text('J$j'))),
          ],
          onChanged: (v) => setState(() => _filterJob = v),
        ),
      ],
    );
  }

  Widget _buildEnergyHistogramCard(
    List<dynamic> rows,
    Map<String, dynamic>? peakMachine,
  ) {
    final parsed = rows
        .whereType<Map<String, dynamic>>()
        .map(
          (r) => _EnergySlice(
            machine: (r['machine'] as num?)?.toInt() ?? 0,
            energyKwh: (r['energy_kwh'] as num?)?.toDouble() ?? 0.0,
          ),
        )
        .toList()
      ..sort((a, b) => a.machine.compareTo(b.machine));
    final maxEnergy = parsed.fold<double>(0.0, (mx, e) => math.max(mx, e.energyKwh));
    final peakMachineId = (peakMachine?['machine'] as num?)?.toInt();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Histogramme - consommation par machine',
              style: TextStyle(fontWeight: FontWeight.w700, color: _AuditPalette.textPrimary),
            ),
            const SizedBox(height: 8),
            if (peakMachineId != null)
              Text(
                'Machine au pic: M$peakMachineId (${((peakMachine?['energy_kwh'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(3)} kWh)',
                style: const TextStyle(
                  color: _AuditPalette.barPeak,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              height: 260,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: parsed.map((slice) {
                  final isPeak = slice.machine == peakMachineId;
                  final heightFactor = maxEnergy <= 0 ? 0.0 : (slice.energyKwh / maxEnergy);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            slice.energyKwh.toStringAsFixed(3),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                              color: isPeak ? _AuditPalette.barPeak : _AuditPalette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: (heightFactor * 170).clamp(8, 170).toDouble(),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: isPeak ? _AuditPalette.barPeakLight : _AuditPalette.barNormal,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'M${slice.machine}',
                            style: TextStyle(
                              fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                              color: isPeak ? _AuditPalette.barPeak : _AuditPalette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'kWh',
              style: TextStyle(fontSize: 11, color: _AuditPalette.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _kpiBox(String title, String value) {
    return Container(
      width: 168,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _AuditPalette.kpiTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _AuditPalette.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: _AuditPalette.textSecondary, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, color: _AuditPalette.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _EnergySlice {
  _EnergySlice({required this.machine, required this.energyKwh});//constructeur de la classe _EnergySlice   boite de données manchine et energie ensuite elle manipule entre ces deux données.

  final int machine;
  final double energyKwh;
}

class _PieChartPainter extends CustomPainter {
  _PieChartPainter({
    required this.slices,
    required this.colors,
    this.donutColor = Colors.white,
  });

  final List<_EnergySlice> slices;
  final List<Color> colors;
  final Color donutColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0.0, (s, e) => s + e.energyKwh);
    if (total <= 0) {
      return;
    }
    final rect = Offset.zero & size;
    var startAngle = -math.pi / 2;
    for (final slice in slices) {
      final sweep = (slice.energyKwh / total) * (2 * math.pi);
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = colors[slice.machine % colors.length];
      canvas.drawArc(rect, startAngle, sweep, true, paint);
      startAngle += sweep;
    }
    final donutPaint = Paint()..color = donutColor;
    canvas.drawCircle(size.center(Offset.zero), size.shortestSide * 0.24, donutPaint);
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.colors != colors ||
        oldDelegate.donutColor != donutColor;
  }
}
