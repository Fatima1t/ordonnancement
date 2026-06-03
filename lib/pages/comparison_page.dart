import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:universal_html/html.dart' as html;

import '../services/ordonnancer_api.dart';
import '../navigation/comparaison_navigation.dart';
import '../theme/app_theme.dart';
import '../documentation/mode_documentation.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'comparison_sort.dart';
import 'objectif_planification.dart';
import 'comparison_rules_choice_page.dart';
import 'regles_comparaison.dart';
import 'compare_two_rules_page.dart';
import 'results_page.dart';

/// Étape 3 : classement calculé (sommes pondérées) avec poids figés.
class ComparisonResultsPage extends StatefulWidget {
  const ComparisonResultsPage({
    super.key,
    required this.data,
    required this.objectif,
    required this.poidsTemps,
    required this.poidsEnergie,
    required this.poidsPic,
    required this.reglesActivesInitiales,
  });

  final Map<String, dynamic> data;
  final ObjectifPlanification objectif;
  final double poidsTemps;
  final double poidsEnergie;
  final double poidsPic;
  final Set<String> reglesActivesInitiales;

  @override
  State<ComparisonResultsPage> createState() => _ComparisonResultsPageState();
}

/// Alias historique (éviter de casser d’éventuelles références).
typedef ComparisonPage = ComparisonResultsPage;

class _ComparisonResultsPageState extends State<ComparisonResultsPage> {
  bool _ouvertureEnCours = false;
  late Set<String> _reglesActives;

  @override
  void initState() {
    super.initState();
    _reglesActives = widget.reglesActivesInitiales
        .map((s) => s.toUpperCase())
        .toSet();
  }

  List<Map<String, dynamic>> _lignesFiltrees() {
    final toutes = lireLignesComparaison(widget.data);
    return filtrerLignesParRegles(toutes, _reglesActives);
  }

  List<Map<String, dynamic>> _classement(List<Map<String, dynamic>> rows) {
    return trierLignesComparaison(
      rows,
      ModeClassementComparaison.scorePondere,
      poidsTemps: widget.poidsTemps,
      poidsEnergie: widget.poidsEnergie,
      poidsPic: widget.poidsPic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _lignesFiltrees();
    final classement = _classement(rows);
    final docComparaison = contexteDocDepuisComparaison(rows: rows);
    final nomsPossibles = nomsReglesDansComparaison(lireLignesComparaison(widget.data));
    final libelleRegles = _reglesActives.length == nomsPossibles.length
        ? 'Toutes les règles (${nomsPossibles.length})'
        : '${_reglesActives.length} règle(s) : ${_reglesActives.join(', ')}';

    return Scaffold(
      appBar: AppBar(
        title: AppBarModeTitle(
          pageTitle: 'Classement',
          modeLabel: widget.objectif.libelleCourt,
          accentColor: widget.objectif.couleurAccent(context),
        ),
        actions: appBarActionsWithAbout(
          about: AppAboutButton(
            cible: DocumentationCible.classement,
            objectif: widget.objectif,
            comparaison: docComparaison,
          ),
          [
            IconButton(
              tooltip: 'Comparer 2 règles (Gantt + KPI)',
              icon: const Icon(Icons.compare_arrows_rounded),
              onPressed: () {
                final request = (widget.data['request_payload'] as Map?)?.cast<String, dynamic>();
                if (request == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Données atelier introuvables.')),
                  );
                  return;
                }
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CompareTwoRulesPage(requestPayload: request),
                  ),
                );
              },
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.download_rounded),
              onSelected: (fmt) {
                if (fmt == 'csv') _exportCsv(context, classement, rows);
                if (fmt == 'xlsx') _exportExcel(context, classement, rows);
                if (fmt == 'pdf') _exportPdf(context, classement, rows);
              },
              itemBuilder: (bc) => const [
                PopupMenuItem(value: 'csv', child: LabelIcon(Icons.description, 'CSV')),
                PopupMenuItem(value: 'xlsx', child: LabelIcon(Icons.table_view, 'Excel')),
                PopupMenuItem(value: 'pdf', child: LabelIcon(Icons.picture_as_pdf, 'PDF')),
              ],
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              _bandeauRegles(context, libelleRegles),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Sélectionnez au moins un algorithme.'),
                  ),
                )
              else
                _tableauComparaison(context, classement, rows),
            ],
          ),
          if (_ouvertureEnCours)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x42000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ComparaisonNavigation.retourSaisie(
          context,
          objectif: widget.objectif,
        ),
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Retour aux données'),
      ),
    );
  }

  Widget _bandeauRegles(BuildContext context, String libelle) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.filter_list_rounded, size: 20, color: widget.objectif.couleurAccent(context)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(libelle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ComparisonRulesChoicePage(
                      data: widget.data,
                      objectif: widget.objectif,
                      poidsTemps: widget.poidsTemps,
                      poidsEnergie: widget.poidsEnergie,
                      poidsPic: widget.poidsPic,
                      reglesInitiales: _reglesActives,
                    ),
                  ),
                );
              },
              child: const Text('Modifier'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableauComparaison(
    BuildContext context,
    List<Map<String, dynamic>> classement,
    List<Map<String, dynamic>> rows,
  ) {
    final picVarie = metriqueVarieEntreRegles(rows, 'parallelisme_max');
    final wT = widget.poidsTemps.round();
    final wE = widget.poidsEnergie.round();
    final wP = widget.poidsPic.round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Comparaison des règles', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'C = valeur normalisée (0 = meilleur) · Score = poids × C',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppPalette.slate600),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 44,
                dataRowMinHeight: 48,
                columns: [
                  const DataColumn(label: Text('Rang', style: TextStyle(fontWeight: FontWeight.bold))),
                  const DataColumn(label: Text('Règle', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('C₁\n(poids $wT)', style: _enteteColonne)),
                  DataColumn(label: Text('C₂\n(poids $wE)', style: _enteteColonne)),
                  if (picVarie) DataColumn(label: Text('C₃\n(poids $wP)', style: _enteteColonne)),
                  const DataColumn(
                    label: Text('Score\n(poids × norme)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
                rows: List.generate(classement.length, (i) {
                  final r = classement[i];
                  final d = calculerDetailScore(
                    r,
                    rows,
                    poidsTemps: widget.poidsTemps,
                    poidsEnergie: widget.poidsEnergie,
                    poidsPic: widget.poidsPic,
                  );
                  final meilleur = i == 0;
                  final styleLigne = TextStyle(
                    fontWeight: meilleur ? FontWeight.w700 : FontWeight.w500,
                    color: meilleur ? AppPalette.emerald600 : null,
                  );
                  return DataRow(
                    color: meilleur
                        ? WidgetStateProperty.all(AppPalette.teal50)
                        : null,
                    onSelectChanged: (_) => _ouvrirResultat(r),
                    cells: [
                      DataCell(Text('${i + 1}', style: styleLigne)),
                      DataCell(Text('${r['nom']}', style: styleLigne)),
                      DataCell(Text(d.normTemps.toStringAsFixed(2), style: styleLigne)),
                      DataCell(Text(d.normEnergie.toStringAsFixed(2), style: styleLigne)),
                      if (picVarie) DataCell(Text(d.normPic.toStringAsFixed(2), style: styleLigne)),
                      DataCell(
                        Text(
                          libelleScorePondere(
                            d,
                            poidsTemps: widget.poidsTemps,
                            poidsEnergie: widget.poidsEnergie,
                            poidsPic: widget.poidsPic,
                            picVarie: picVarie,
                          ),
                          style: styleLigne.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const TextStyle _enteteColonne = TextStyle(fontWeight: FontWeight.bold, fontSize: 12);

  Future<void> _ouvrirResultat(Map<String, dynamic> row) async {
    if (_ouvertureEnCours) return;
    final request = (widget.data['request_payload'] as Map?)?.cast<String, dynamic>();
    if (request == null) return;

    setState(() => _ouvertureEnCours = true);
    final nom = '${row['nom'] ?? ''}';
    try {
      final decoded = await OrdonnancerApi.simulerRegle(request, regle: nom);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ResultsPage(
            data: Map<String, dynamic>.from(decoded)..['request_payload'] = request,
            objectif: widget.objectif,
            fluxComparaison: ContexteFluxComparaison(
              data: widget.data,
              objectif: widget.objectif,
              poidsTemps: widget.poidsTemps,
              poidsEnergie: widget.poidsEnergie,
              poidsPic: widget.poidsPic,
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur serveur.')),
        );
      }
    } finally {
      if (mounted) setState(() => _ouvertureEnCours = false);
    }
  }

  void _exportCsv(BuildContext context, List<Map<String, dynamic>> classement, List<Map<String, dynamic>> rows) {
    final sb = StringBuffer()..writeln('Rang,Regle,Makespan,Energie,Pic');
    for (var i = 0; i < classement.length; i++) {
      final r = classement[i];
      sb.writeln(
        '${i + 1},${r['nom']},${r['makespan']},${r['energie']},${r['parallelisme_max']}',
      );
    }
    final blob = html.Blob([utf8.encode(sb.toString())], 'text/csv;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'classement.csv')
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  void _exportExcel(BuildContext context, List<Map<String, dynamic>> classement, List<Map<String, dynamic>> rows) {
    final sb = StringBuffer()
      ..writeln('<?xml version="1.0"?><Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet">'
          '<Worksheet ss:Name="Classement"><Table>');
    sb.writeln('<Row><Cell><Data ss:Type="String">Rang</Data></Cell>'
        '<Cell><Data ss:Type="String">Regle</Data></Cell>'
        '<Cell><Data ss:Type="String">Makespan</Data></Cell>'
        '<Cell><Data ss:Type="String">Energie</Data></Cell>'
        '<Cell><Data ss:Type="String">Pic</Data></Cell></Row>');
    for (var i = 0; i < classement.length; i++) {
      final r = classement[i];
      sb.writeln('<Row><Cell><Data ss:Type="Number">${i + 1}</Data></Cell>'
          '<Cell><Data ss:Type="String">${r['nom']}</Data></Cell>'
          '<Cell><Data ss:Type="Number">${r['makespan']}</Data></Cell>'
          '<Cell><Data ss:Type="Number">${r['energie']}</Data></Cell>'
          '<Cell><Data ss:Type="Number">${r['parallelisme_max']}</Data></Cell></Row>');
    }
    sb.writeln('</Table></Worksheet></Workbook>');
    final blob = html.Blob([utf8.encode(sb.toString())], 'application/vnd.ms-excel');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'classement.xls')
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  Future<void> _exportPdf(
    BuildContext context,
    List<Map<String, dynamic>> classement,
    List<Map<String, dynamic>> rows,
  ) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Text('Classement — ${widget.objectif.libelleCourt}', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: ['Rang', 'Règle', 'Makespan', 'Énergie', 'Pic'],
            data: List.generate(classement.length, (i) {
              final r = classement[i];
              return [
                '${i + 1}',
                '${r['nom']}',
                '${r['makespan']}',
                '${r['energie']}',
                '${r['parallelisme_max']}',
              ];
            }),
          ),
        ],
      ),
    );
    final blob = html.Blob([await pdf.save()], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'classement.pdf')
      ..click();
    html.Url.revokeObjectUrl(url);
  }
}

class LabelIcon extends StatelessWidget {
  const LabelIcon(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppPalette.amber500),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
