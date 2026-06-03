import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:universal_html/html.dart' as html;

/// Export CSV / Excel / PDF d’un rapport règle (résultat ou audit).
class RapportRegleExport {
  RapportRegleExport._();

  static void exporter(
    BuildContext context, {
    required String format,
    required String regle,
    required Map<String, dynamic> audit,
    required List<dynamic> gantt,
    num? makespan,
    num? energie,
    num? pic,
    String? modeLibelle,
    int? poidsTemps,
    int? poidsEnergie,
    int? poidsPic,
  }) {
    final data = {
      'regle': regle,
      'makespan': makespan,
      'energie': energie,
      'parallelisme_max': pic,
      'audit': audit,
      'gantt': gantt,
      'mode': modeLibelle,
      'poids_temps': poidsTemps,
      'poids_energie': poidsEnergie,
      'poids_pic': poidsPic,
      'date_export': DateTime.now().toIso8601String(),
    };
    switch (format) {
      case 'csv':
        _exportCsv(context, data);
      case 'xlsx':
        _exportExcel(context, data);
      case 'pdf':
        _exportPdf(context, data);
    }
  }

  static List<String> _lignesRapportComplet(Map<String, dynamic> data) {
    final audit = (data['audit'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final gantt = (data['gantt'] as List<dynamic>?) ?? const <dynamic>[];
    final machines = (audit['energy_by_machine'] as List<dynamic>?) ?? const <dynamic>[];
    final util = (audit['machine_utilisation'] as List<dynamic>?) ?? const <dynamic>[];
    final peak = audit['peak_machine_energy'] as Map<String, dynamic>?;
    final regle = '${data['regle'] ?? '—'}';
    final totalKwh = audit['total_energy_kwh'] ?? data['energie'];
    final activeKwh = audit['active_energy_kwh'];
    final idleKwh = audit['idle_energy_kwh'];
    final pctActive = _pct(activeKwh, totalKwh);
    final pctIdle = _pct(idleKwh, totalKwh);
    final statsGantt = _statsGantt(gantt);

    final lines = <String>[
      '=== RAPPORT ORDONNANCEMENT FJSP ===',
      'Date export,${data['date_export'] ?? ''}',
      'Règle,$regle',
      if (data['mode'] != null) 'Mode comparaison,${data['mode']}',
      if (data['poids_temps'] != null)
        'Importances (temps · énergie · pic),${data['poids_temps']} · ${data['poids_energie']} · ${data['poids_pic']}',
      '',
      '--- Synthèse planning ---',
      'Makespan (min),${data['makespan'] ?? ''}',
      'Pic parallélisme max,${data['parallelisme_max'] ?? ''}',
      'Nb opérations Gantt,${statsGantt.nbOps}',
      'Nb jobs,${statsGantt.nbJobs}',
      'Nb machines utilisées,${statsGantt.nbMachines}',
      'Durée totale planifiée (min),${statsGantt.dureeTotale.toStringAsFixed(2)}',
      '',
      '--- Indicateurs atelier (audit) ---',
      'Flow moyen (min),${audit['avg_flow_time'] ?? ''}',
      'Retard moyen (min),${audit['avg_tardiness'] ?? ''}',
      'Charge totale machines (min),${audit['total_busy_time'] ?? ''}',
      'Énergie totale (kWh),$totalKwh',
      'Énergie active (kWh),$activeKwh',
      'Énergie idle (kWh),$idleKwh',
      'Part énergie active (%),$pctActive',
      'Part énergie idle (%),$pctIdle',
      '',
    ];

    if (peak != null) {
      lines.addAll([
        '--- Machine la plus consommatrice ---',
        'Machine,M${peak['machine'] ?? ''}',
        'Énergie totale (kWh),${peak['energy_kwh'] ?? ''}',
        'Énergie active (kWh),${peak['active_energy_kwh'] ?? ''}',
        'Énergie idle (kWh),${peak['idle_energy_kwh'] ?? ''}',
        'Temps occupé (min),${peak['busy_time'] ?? ''}',
        'Temps idle (min),${peak['idle_time'] ?? ''}',
        'Puissance normale (kW),${peak['normal_kw'] ?? peak['kw'] ?? ''}',
        'Puissance idle (kW),${peak['idle_kw'] ?? ''}',
        '',
      ]);
    }

    lines.addAll([
      '--- Détail énergie par machine ---',
      'Machine,Temps occupé (min),Temps idle (min),kW normal,kW idle,Énergie active (kWh),Énergie idle (kWh),Énergie totale (kWh)',
      ...machines.map((m) {
        final r = m as Map<String, dynamic>;
        return 'M${r['machine']},${r['busy_time']},${r['idle_time']},${r['normal_kw'] ?? r['kw']},${r['idle_kw']},'
            '${r['active_energy_kwh']},${r['idle_energy_kwh']},${r['energy_kwh']}';
      }),
      '',
      '--- Utilisation par machine ---',
      'Machine,Temps occupé (min),Utilisation (%)',
      ...util.map((m) {
        final r = m as Map<String, dynamic>;
        return 'M${r['machine']},${r['busy_time']},${r['utilisation_pct'] ?? r['utilisation']}';
      }),
      '',
      '--- Planning Gantt (opérations) ---',
      'Job,Opération,Machine,Début (min),Fin (min),Durée (min),Libellé',
      ...gantt.map((g) {
        final row = g as Map<String, dynamic>;
        final start = _num(row['start']);
        final end = _num(row['end']);
        final duree = start != null && end != null ? (end - start).toStringAsFixed(2) : '';
        return 'J${row['job']},${row['op_index']},M${row['machine']},$start,$end,$duree,${_csvEscape(row['label'])}';
      }),
    ]);
    return lines;
  }

  static Future<void> _exportCsv(BuildContext context, Map<String, dynamic> data) async {
    final regle = '${data['regle'] ?? 'rapport'}';
    _downloadBytes(
      context: context,
      filename: 'rapport_audit_$regle.csv',
      bytes: utf8.encode(_lignesRapportComplet(data).join('\n')),
      mimeType: 'text/csv;charset=utf-8',
    );
  }

  static Future<void> _exportExcel(BuildContext context, Map<String, dynamic> data) async {
    final regle = '${data['regle'] ?? 'rapport'}';
    final lignes = _lignesRapportComplet(data);
    final sb = StringBuffer()
      ..writeln('<?xml version="1.0"?>')
      ..writeln('<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet">')
      ..writeln('<Worksheet ss:Name="Rapport"><Table>');

    for (final line in lignes) {
      if (line.isEmpty) continue;
      final parts = line.split(',');
      sb.write('<Row>');
      for (final p in parts) {
        final isNum = double.tryParse(p) != null;
        sb.write(
          isNum
              ? '<Cell><Data ss:Type="Number">$p</Data></Cell>'
              : '<Cell><Data ss:Type="String">${_xmlEscape(p)}</Data></Cell>',
        );
      }
      sb.writeln('</Row>');
    }
    sb.writeln('</Table></Worksheet></Workbook>');

    _downloadBytes(
      context: context,
      filename: 'rapport_audit_$regle.xls',
      bytes: utf8.encode(sb.toString()),
      mimeType: 'application/vnd.ms-excel',
    );
  }

  static Future<void> _exportPdf(BuildContext context, Map<String, dynamic> data) async {
    final audit = (data['audit'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final machines = (audit['energy_by_machine'] as List<dynamic>?) ?? const <dynamic>[];
    final util = (audit['machine_utilisation'] as List<dynamic>?) ?? const <dynamic>[];
    final peak = audit['peak_machine_energy'] as Map<String, dynamic>?;
    final regle = '${data['regle'] ?? '—'}';
    final stats = _statsGantt((data['gantt'] as List<dynamic>?) ?? const <dynamic>[]);
    final totalKwh = audit['total_energy_kwh'] ?? data['energie'];

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Text('Rapport audit — $regle', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          if (data['mode'] != null) pw.Text('Mode : ${data['mode']}'),
          pw.Text('Export : ${data['date_export']}', style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 12),
          pw.Text('Synthèse planning', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text('Makespan : ${data['makespan'] ?? '—'} min · Pic parallélisme : ${data['parallelisme_max'] ?? '—'}'),
          pw.Text('${stats.nbOps} opérations · ${stats.nbJobs} jobs · ${stats.nbMachines} machines'),
          pw.SizedBox(height: 10),
          pw.Text('Indicateurs atelier', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text('Flow moyen : ${audit['avg_flow_time'] ?? '—'} min · Retard : ${audit['avg_tardiness'] ?? '—'} min'),
          pw.Text('Charge totale : ${audit['total_busy_time'] ?? '—'} min'),
          pw.Text('Énergie : $totalKwh kWh (active ${audit['active_energy_kwh']} · idle ${audit['idle_energy_kwh']})'),
          if (peak != null) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              'Pic consommation : machine M${peak['machine']} — ${peak['energy_kwh']} kWh',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
          if (machines.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('Énergie par machine', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.TableHelper.fromTextArray(
              headers: ['M', 'Occupé', 'Idle', 'kWh act.', 'kWh idle', 'Total'],
              data: machines.map((m) {
                final r = m as Map<String, dynamic>;
                return [
                  'M${r['machine']}',
                  '${r['busy_time']}',
                  '${r['idle_time']}',
                  '${r['active_energy_kwh']}',
                  '${r['idle_energy_kwh']}',
                  '${r['energy_kwh']}',
                ];
              }).toList(),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ],
          if (util.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('Utilisation machines', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.TableHelper.fromTextArray(
              headers: ['M', 'Temps occupé', 'Utilisation %'],
              data: util.map((m) {
                final r = m as Map<String, dynamic>;
                return ['M${r['machine']}', '${r['busy_time']}', '${r['utilisation_pct']}'];
              }).toList(),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ],
      ),
    );

    final bytes = await pdf.save();
    if (!context.mounted) return;
    _downloadBytes(
      context: context,
      filename: 'rapport_audit_$regle.pdf',
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }

  static _StatsGantt _statsGantt(List<dynamic> gantt) {
    final jobs = <int>{};
    final machines = <int>{};
    var duree = 0.0;
    for (final g in gantt) {
      if (g is! Map) continue;
      final row = Map<String, dynamic>.from(g);
      jobs.add((row['job'] as num?)?.toInt() ?? 0);
      machines.add((row['machine'] as num?)?.toInt() ?? 0);
      final s = _num(row['start']);
      final e = _num(row['end']);
      if (s != null && e != null) duree += e - s;
    }
    return _StatsGantt(
      nbOps: gantt.length,
      nbJobs: jobs.length,
      nbMachines: machines.length,
      dureeTotale: duree,
    );
  }

  static String _pct(Object? part, Object? total) {
    final p = _num(part);
    final t = _num(total);
    if (p == null || t == null || t == 0) return '—';
    return (100 * p / t).toStringAsFixed(1);
  }

  static num? _num(Object? v) {
    if (v is num) return v;
    return num.tryParse('$v');
  }

  static String _csvEscape(Object? v) {
    final s = '${v ?? ''}'.replaceAll('"', '""');
    return s.contains(',') || s.contains('"') ? '"$s"' : s;
  }

  static String _xmlEscape(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

  static void _downloadBytes({
    required BuildContext context,
    required String filename,
    required List<int> bytes,
    required String mimeType,
  }) {
    try {
      final blob = html.Blob([bytes], mimeType);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..download = filename
        ..style.display = 'none';
      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      html.Url.revokeObjectUrl(url);
    } catch (_) {}
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Rapport exporté : $filename')));
  }
}

class _StatsGantt {
  const _StatsGantt({
    required this.nbOps,
    required this.nbJobs,
    required this.nbMachines,
    required this.dureeTotale,
  });

  final int nbOps;
  final int nbJobs;
  final int nbMachines;
  final double dureeTotale;
}
