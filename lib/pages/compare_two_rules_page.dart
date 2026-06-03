import 'package:flutter/material.dart';

import '../services/ordonnancer_api.dart';
import '../theme/app_theme.dart';
import '../widgets/about_app.dart';
import '../widgets/gantt_compact.dart';
import 'regles_comparaison.dart';

/// Compare deux règles : KPIs + Gantt côte à côte.
class CompareTwoRulesPage extends StatefulWidget {
  const CompareTwoRulesPage({
    super.key,
    required this.requestPayload,
    this.regleA,
    this.regleB,
  });

  final Map<String, dynamic> requestPayload;
  final String? regleA;
  final String? regleB;

  @override
  State<CompareTwoRulesPage> createState() => _CompareTwoRulesPageState();
}

class _CompareTwoRulesPageState extends State<CompareTwoRulesPage> {
  late String _regleA;
  late String _regleB;
  bool _loading = false;
  Map<String, dynamic>? _dataA;
  Map<String, dynamic>? _dataB;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _regleA = widget.regleA ?? 'FIFO';
    _regleB = widget.regleB ?? 'SPT';
  }

  Future<void> _comparer() async {
    setState(() {
      _loading = true;
      _erreur = null;
      _dataA = null;
      _dataB = null;
    });
    try {
      final a = await OrdonnancerApi.simulerRegle(widget.requestPayload, regle: _regleA);
      final b = await OrdonnancerApi.simulerRegle(widget.requestPayload, regle: _regleB);
      if (!mounted) return;
      setState(() {
        _dataA = a;
        _dataB = b;
        _loading = false;
      });
    } on OrdonnancerException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final regles = reglesComparaisonDisponibles;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comparer 2 règles'),
        actions: appBarActionsWithAbout(const []),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _selecteur('Règle A', _regleA, regles, (v) => setState(() => _regleA = v))),
              const SizedBox(width: 12),
              Expanded(child: _selecteur('Règle B', _regleB, regles, (v) => setState(() => _regleB = v))),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loading || _regleA == _regleB ? null : _comparer,
            icon: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppPalette.slate950),
                  )
                : const Icon(Icons.compare_arrows_rounded),
            label: Text(_loading ? 'Simulation…' : 'Comparer'),
          ),
          if (_regleA == _regleB)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Choisissez deux règles différentes.', style: TextStyle(color: AppPalette.rose600)),
            ),
          if (_erreur != null) ...[
            const SizedBox(height: 12),
            Text(_erreur!, style: const TextStyle(color: AppPalette.rose600)),
          ],
          if (_dataA != null && _dataB != null) ...[
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final cote = constraints.maxWidth > 700;
                if (cote) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _panneauRegle(_regleA, _dataA!)),
                      const SizedBox(width: 12),
                      Expanded(child: _panneauRegle(_regleB, _dataB!)),
                    ],
                  );
                }
                return Column(
                  children: [
                    _panneauRegle(_regleA, _dataA!),
                    const SizedBox(height: 16),
                    _panneauRegle(_regleB, _dataB!),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _selecteur(
    String label,
    String value,
    List<String> items,
    ValueChanged<String> onChanged,
  ) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          items: items.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _panneauRegle(String nom, Map<String, dynamic> data) {
    final audit = (data['audit'] as Map<String, dynamic>?) ?? {};
    final energie = (audit['total_energy_kwh'] as num?)?.toDouble() ??
        (data['energie'] as num?)?.toDouble() ??
        0.0;
    final gantt = (data['gantt'] as List<dynamic>?) ?? const [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nom, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 10),
            _kpi('Makespan', '${data['makespan']} min'),
            _kpi('Énergie', '${energie.toStringAsFixed(3)} kWh'),
            _kpi('Pic parallélisme', '${data['parallelisme_max'] ?? '—'}'),
            const SizedBox(height: 12),
            GanttCompact(gantt: gantt, titre: 'Gantt'),
          ],
        ),
      ),
    );
  }

  Widget _kpi(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: AppPalette.slate500, fontSize: 12)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
