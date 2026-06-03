import 'package:flutter/material.dart';

import '../documentation/mode_documentation.dart';
import '../pages/objectif_planification.dart';

/// Bouton ℹ️ — documentation selon la page / le mode.
class AppAboutButton extends StatelessWidget {
  const AppAboutButton({
    super.key,
    this.cible = DocumentationCible.application,
    this.objectif,
    this.comparaison,
  });

  final DocumentationCible cible;
  final ObjectifPlanification? objectif;
  final ContexteDocumentationComparaison? comparaison;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Guide utilisateur',
      onPressed: () => showDocumentationDialog(
        context,
        cible: cible,
        objectif: objectif,
        comparaison: comparaison,
      ),
      icon: const Icon(Icons.menu_book_outlined),
    );
  }
}

/// @deprecated Utiliser [showDocumentationDialog].
void showAppAboutDialog(BuildContext context) {
  showDocumentationDialog(context, cible: DocumentationCible.application);
}

List<Widget> appBarActionsWithAbout(
  List<Widget> autres, {
  AppAboutButton? about,
}) {
  return [about ?? const AppAboutButton(), ...autres];
}
