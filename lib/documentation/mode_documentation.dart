import 'package:flutter/material.dart';

import '../pages/comparison_sort.dart';
import '../pages/objectif_planification.dart';
import '../theme/app_theme.dart';

/// Quelle documentation afficher dans « À propos ».
enum DocumentationCible {
  application,
  choixMode,
  temps,
  equilibre,
  energie,
  troisModes,
  poids,
  classement,
  resultatRegle,
}

/// Infos dynamiques de la comparaison en cours (sans détails de calcul).
class ContexteDocumentationComparaison {
  const ContexteDocumentationComparaison({
    this.groupesMemePlanning = const [],
  });

  final List<List<String>> groupesMemePlanning;
}

List<List<String>> groupesReglesMemePlanning(List<Map<String, dynamic>> rows) {
  final sig = <String, List<String>>{};
  for (final r in rows) {
    final s = r['planning_signature']?.toString();
    if (s == null || s.isEmpty) continue;
    sig.putIfAbsent(s, () => []).add('${r['nom']}');
  }
  return sig.values.where((g) => g.length > 1).map((g) => List<String>.from(g)..sort()).toList();
}

Future<void> showDocumentationDialog(
  BuildContext context, {
  required DocumentationCible cible,
  ObjectifPlanification? objectif,
  ContexteDocumentationComparaison? comparaison,
  bool bienvenue = false,
}) {
  final doc = _documentationPour(cible, objectif, comparaison);
  final accent = _accentPour(cible, objectif, context);
  final etape = _etapeGuide(cible);

  return showDialog<void>(
    context: context,
    barrierDismissible: !bienvenue,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.menu_book_rounded, size: 40, color: accent),
      title: Text(bienvenue ? 'Bienvenue' : doc.titreDialogue),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (bienvenue) ...[
                const Text(
                  'Première ouverture : voici comment utiliser l’application. '
                  'Ce message ne s’affichera qu’une fois ; le guide reste accessible via l’icône livre.',
                  style: TextStyle(fontSize: 13, height: 1.45, color: AppPalette.slate600),
                ),
                const SizedBox(height: 14),
              ],
              _guideUtilisateur(etapeActive: etape, accent: accent),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Détails — ${doc.sousTitrePage}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 10),
              doc.corps,
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
      ],
    ),
  );
}

class _Doc {
  const _Doc({
    required this.titreDialogue,
    required this.sousTitrePage,
    required this.corps,
  });

  final String titreDialogue;
  final String sousTitrePage;
  final Widget corps;
}

int _etapeGuide(DocumentationCible cible) {
  switch (cible) {
    case DocumentationCible.choixMode:
    case DocumentationCible.application:
      return 1;
    case DocumentationCible.temps:
    case DocumentationCible.equilibre:
    case DocumentationCible.energie:
    case DocumentationCible.troisModes:
      return 2;
    case DocumentationCible.poids:
    case DocumentationCible.classement:
    case DocumentationCible.resultatRegle:
      return 3;
  }
}

const _etapesGuide = [
  (titre: 'Choisir un mode', detail: 'Temps minimal, Équilibre ou Moins d’énergie.'),
  (titre: 'Saisir l’atelier', detail: 'Jobs, durées, machines, scénarios — puis lancer la simulation.'),
  (titre: 'Comparer les règles', detail: 'Ajuster l’importance des critères si besoin, consulter le classement, ouvrir le détail.'),
];

Widget _guideUtilisateur({required int etapeActive, required Color accent}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Comment utiliser l’application',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      const SizedBox(height: 4),
      const Text(
        'Suivez ces trois étapes dans l’ordre. L’étape en cours est mise en évidence.',
        style: TextStyle(fontSize: 12, height: 1.4, color: AppPalette.slate600),
      ),
      const SizedBox(height: 12),
      ...List.generate(_etapesGuide.length, (i) {
        final n = i + 1;
        final active = n == etapeActive;
        final e = _etapesGuide[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? accent : AppPalette.slate200,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$n',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: active ? Colors.white : AppPalette.slate600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.titre,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: active ? AppPalette.slate900 : AppPalette.slate600,
                      ),
                    ),
                    Text(
                      e.detail,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: active ? AppPalette.slate600 : AppPalette.slate500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    ],
  );
}

Color _accentPour(DocumentationCible cible, ObjectifPlanification? objectif, BuildContext context) {
  if (objectif != null) return objectif.couleurAccent(context);
  switch (cible) {
    case DocumentationCible.troisModes:
      return AppPalette.slate800;
    default:
      return AppPalette.amber500;
  }
}

_Doc _documentationPour(
  DocumentationCible cible,
  ObjectifPlanification? objectif,
  ContexteDocumentationComparaison? ctx,
) {
  switch (cible) {
    case DocumentationCible.application:
      return _Doc(
        titreDialogue: 'Guide utilisateur',
        sousTitrePage: 'Application',
        corps: _corpsColonnes([
          _bloc(
            'À quoi sert cette app ?',
            'Simulateur FJSP : comparez FIFO, SPT, MWKR, etc. selon le temps, l’énergie et le pic de charge.',
          ),
          _blocFormule(),
        ]),
      );
    case DocumentationCible.choixMode:
      return _Doc(
        titreDialogue: 'Guide utilisateur',
        sousTitrePage: 'Étape 1 — Choisir un mode',
        corps: _corpsColonnes([
          _bloc(
            'Votre choix',
            'Le mode oriente le classement vers le temps, un compromis, ou l’énergie. '
            'Vous pourrez affiner plus tard, ou comparer les 3 modes depuis la page de saisie.',
          ),
          _bloc('Temps minimal', 'Favorise les règles qui terminent le plus tôt.'),
          _bloc('Équilibre', 'Tient compte du temps, de l’énergie et du pic de charge.'),
          _bloc('Moins d’énergie', 'Favorise les règles les plus économes en kWh.'),
        ]),
      );
    case DocumentationCible.temps:
      return _docMode(ObjectifPlanification.temps, ctx, 'Saisie — mode Temps');
    case DocumentationCible.equilibre:
      return _docMode(ObjectifPlanification.equilibre, ctx, 'Saisie — mode Équilibre');
    case DocumentationCible.energie:
      return _docMode(ObjectifPlanification.energie, ctx, 'Saisie — mode Énergie');
    case DocumentationCible.troisModes:
      return _Doc(
        titreDialogue: 'Guide utilisateur',
        sousTitrePage: 'Saisie — 3 modes',
        corps: _corpsColonnes([
          _bloc(
            'Option',
            'Depuis la saisie, lancez une comparaison avec les trois objectifs en parallèle pour voir quel mode change le classement.',
          ),
          _bloc('Temps', 'Classement orienté délai.'),
          _bloc('Équilibre', 'Classement équilibré.'),
          _bloc('Énergie', 'Classement orienté consommation.'),
          ..._blocsMemePlanning(ctx),
        ]),
      );
    case DocumentationCible.poids:
      final mode = objectif ?? ObjectifPlanification.equilibre;
      return _Doc(
        titreDialogue: 'Guide utilisateur',
        sousTitrePage: 'Importances — ${mode.libelleCourt}',
        corps: _corpsColonnes([
          _bloc('Mode', mode.description),
          _bloc(
            'Curseurs (0 à 5)',
            '0 = critère ignoré · 5 = très important. Ajustez puis calculez le classement.',
          ),
          _blocFormule(),
          ..._blocsMemePlanning(ctx),
        ]),
      );
    case DocumentationCible.classement:
      final mode = objectif ?? ObjectifPlanification.equilibre;
      return _Doc(
        titreDialogue: 'Guide utilisateur',
        sousTitrePage: 'Classement — ${mode.libelleCourt}',
        corps: _corpsColonnes([
          _bloc('Mode', mode.libelleCourt),
          _bloc(
            'Lecture',
            'La règle en tête de liste est la meilleure pour votre objectif. Touchez une ligne pour le détail (audit, Gantt).',
          ),
          _blocFormule(),
          ..._blocsMemePlanning(ctx),
        ]),
      );
    case DocumentationCible.resultatRegle:
      return _Doc(
        titreDialogue: 'Guide utilisateur',
        sousTitrePage: 'Détail d’une règle',
        corps: _corpsColonnes([
          _bloc(
            'Cette page',
            'Makespan, énergie et pic pour une règle. L’audit et le Gantt sont dans le bouton en bas de page.',
          ),
        ]),
      );
  }
}

_Doc _docMode(ObjectifPlanification mode, ContexteDocumentationComparaison? ctx, String sousTitre) {
  return _Doc(
    titreDialogue: 'Guide utilisateur',
    sousTitrePage: sousTitre,
    corps: _corpsColonnes([
      _bloc('Objectif', mode.description),
      _blocFormule(),
      ..._blocsMemePlanning(ctx),
    ]),
  );
}

List<Widget> _blocsMemePlanning(ContexteDocumentationComparaison? ctx) {
  if (ctx == null || ctx.groupesMemePlanning.isEmpty) return [];
  final lignes = ctx.groupesMemePlanning.map((g) => '• ${g.join(', ')}').join('\n');
  return [
    _bloc(
      'Plusieurs règles, même planning',
      'Même ordonnancement → mêmes indicateurs.\n\n$lignes',
    ),
  ];
}

Widget _corpsColonnes(List<Widget> sections) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < sections.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        sections[i],
      ],
    ],
  );
}

Widget _blocFormule() {
  return _bloc('Méthode de calcul', texteMethodeCalculScore);
}

Widget _bloc(String titre, String texte) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(titre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      const SizedBox(height: 4),
      Text(texte, style: const TextStyle(height: 1.45, fontSize: 13, color: AppPalette.slate600)),
    ],
  );
}

ContexteDocumentationComparaison contexteDocDepuisComparaison({
  required List<Map<String, dynamic>> rows,
}) {
  return ContexteDocumentationComparaison(
    groupesMemePlanning: groupesReglesMemePlanning(rows),
  );
}
