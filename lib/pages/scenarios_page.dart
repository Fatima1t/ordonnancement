import 'package:flutter/material.dart';

import '../models/atelier_snapshot.dart';
import '../services/scenarios_storage.dart';
import '../theme/app_theme.dart';
import '../widgets/about_app.dart';

/// Liste des ateliers sauvegardés par nom.
class ScenariosPage extends StatefulWidget {
  const ScenariosPage({super.key});

  @override
  State<ScenariosPage> createState() => _ScenariosPageState();
}

class _ScenariosPageState extends State<ScenariosPage> {
  List<SavedScenario> _scenarios = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await ScenariosStorage.loadAll();
    if (!mounted) return;
    setState(() {
      _scenarios = list;
      _loading = false;
    });
  }

  Future<void> _supprimer(SavedScenario s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le scénario ?'),
        content: Text('« ${s.name} » sera définitivement effacé.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    await ScenariosStorage.delete(s.id);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes scénarios'),
        actions: appBarActionsWithAbout(const []),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _scenarios.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Aucun scénario enregistré.\n'
                      'Sur la page saisie atelier, utilisez « Enregistrer le scénario ».',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppPalette.slate600),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _scenarios.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final s = _scenarios[index];
                    final date = DateTime.tryParse(s.createdAt);
                    final dateLabel = date == null
                        ? ''
                        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
                    final snap = AtelierSnapshot.fromRequest(s.request);
                    return Card(
                      child: ListTile(
                        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '$dateLabel · ${snap.nbJobs} jobs · ${snap.nbMachines} machines · ${snap.nbOperations} op.',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'load') {
                              Navigator.pop(context, s.request);
                            } else if (action == 'delete') {
                              await _supprimer(s);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'load', child: Text('Charger dans la saisie')),
                            PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                          ],
                        ),
                        onTap: () => Navigator.pop(context, s.request),
                      ),
                    );
                  },
                ),
    );
  }
}
