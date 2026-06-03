import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Gantt horizontal compact pour comparaison de deux règles.
class GanttCompact extends StatelessWidget {
  const GanttCompact({
    super.key,
    required this.gantt,
    this.titre,
    this.hauteurLane = 26,
  });

  final List<dynamic> gantt;
  final String? titre;
  final double hauteurLane;

  static const List<Color> _couleurs = [
    Color(0xFF0D9488),
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFEA580C),
    Color(0xFFBE123C),
    Color(0xFF65A30D),
  ];

  @override
  Widget build(BuildContext context) {
    final bars = gantt.whereType<Map<String, dynamic>>().toList();
    if (bars.isEmpty) {
      return Text(
        titre == null ? 'Aucun Gantt' : '$titre : aucune barre',
        style: const TextStyle(fontSize: 12, color: AppPalette.slate500),
      );
    }

    final maxEnd = bars.fold<double>(
      0.0,
      (mx, b) => math.max(mx, (b['end'] as num?)?.toDouble() ?? 0.0),
    );
    final byMachine = <int, List<Map<String, dynamic>>>{};
    for (final b in bars) {
      final m = (b['machine'] as num?)?.toInt() ?? 0;
      byMachine.putIfAbsent(m, () => []).add(b);
    }
    final machines = byMachine.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titre != null) ...[
          Text(
            titre!,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
        ],
        ...machines.map((machine) {
          final rows = byMachine[machine]!
            ..sort(
              (a, b) => ((a['start'] as num?)?.toDouble() ?? 0)
                  .compareTo((b['start'] as num?)?.toDouble() ?? 0),
            );
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text(
                    'M$machine',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: hauteurLane,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        return Stack(
                          children: rows.map((bar) {
                            final start = (bar['start'] as num?)?.toDouble() ?? 0.0;
                            final end = (bar['end'] as num?)?.toDouble() ?? 0.0;
                            final job = (bar['job'] as num?)?.toInt() ?? 0;
                            final left = maxEnd <= 0 ? 0.0 : (start / maxEnd) * w;
                            final width = maxEnd <= 0
                                ? 4.0
                                : math.max(4.0, ((end - start) / maxEnd) * w);
                            return Positioned(
                              left: left,
                              top: 2,
                              child: Tooltip(
                                message: 'J$job · ${start.toStringAsFixed(1)}–${end.toStringAsFixed(1)} min',
                                child: Container(
                                  width: width,
                                  height: hauteurLane - 4,
                                  decoration: BoxDecoration(
                                    color: _couleurs[job % _couleurs.length],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
