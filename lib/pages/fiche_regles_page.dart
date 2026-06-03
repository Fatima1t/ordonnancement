import 'package:flutter/material.dart';

import '../data/fiche_regles_data.dart';
import '../theme/app_theme.dart';
import '../widgets/about_app.dart';

/// Fiche mémo : une phrase + quand la règle est favorable.
class FicheReglesPage extends StatelessWidget {
  const FicheReglesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiche mémo des règles'),
        actions: appBarActionsWithAbout(const []),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: ficheReglesOrdonnancement.length,
        itemBuilder: (context, index) {
          final r = ficheReglesOrdonnancement[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppPalette.amber100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          r.code,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppPalette.slate950,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.nomComplet,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(r.resume, style: const TextStyle(height: 1.45)),
                  const SizedBox(height: 10),
                  _ligneLabel(Icons.thumb_up_outlined, 'Favorable quand', r.favorableQuand),
                  const SizedBox(height: 6),
                  _ligneLabel(Icons.warning_amber_outlined, 'Limites', r.limites),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _ligneLabel(IconData icon, String label, String texte) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppPalette.slate500),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: AppPalette.slate800, height: 1.4, fontSize: 13),
              children: [
                TextSpan(text: '$label : ', style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: texte),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
