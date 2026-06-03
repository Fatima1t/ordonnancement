import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/about_app.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.historyKey,
  });

  final String historyKey;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, dynamic>> _history = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();//historique des simulations
    final raw = prefs.getString(widget.historyKey);
    if (!mounted) {
      return;
    }
    if (raw == null || raw.isEmpty) {
      setState(() {
        _history = const [];
        _loading = false;
      });
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        setState(() {
          _history = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          _loading = false;
        });
        return;
      }
    } catch (_) {
      // ignore
    }
    setState(() {
      _history = const [];
      _loading = false;
    });
  }

  Future<void> _clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(widget.historyKey);
    if (!mounted) {
      return;
    }
    setState(() => _history = const []);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: appBarActionsWithAbout([
          if (_history.isNotEmpty)
            TextButton(
              onPressed: _clear,
              child: const Text('Vider'),
            ),
        ]),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? const Center(
                  child: Text(
                    'Aucune simulation enregistrée.',
                    style: TextStyle(color: Color(0xFF6B7280)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _history.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final entry = _history[index];
                    final date = DateTime.tryParse('${entry['created_at'] ?? ''}');
                    final labelDate = date == null
                        ? 'date inconnue'
                        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                    final regle = '${entry['regle'] ?? ''}';
                    final objectif = '${entry['objectif'] ?? '-'}';

                    return Card(
                      child: ListTile(
                        title: Text('[$labelDate] $regle'),
                        subtitle: Text('Objectif: $objectif'),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Recharger paramètres',
                              onPressed: () {
                                Navigator.pop(context, {
                                  'type': 'load_params',
                                  'entry': entry,
                                });
                              },
                              icon: const Icon(Icons.upload_file_outlined),
                            ),
                            IconButton(
                              tooltip: 'Ouvrir résultat',
                              onPressed: () {
                                Navigator.pop(context, {
                                  'type': 'open_result',
                                  'entry': entry,
                                });
                              },
                              icon: const Icon(Icons.open_in_new),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
