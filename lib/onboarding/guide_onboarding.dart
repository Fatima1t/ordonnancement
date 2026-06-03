import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../documentation/mode_documentation.dart';

/// Affichage unique du guide au premier lancement.
class GuideOnboarding {
  GuideOnboarding._();

  static const String _prefsKey = 'guide_onboarding_vu_v1';

  static Future<bool> aDejaEteAffiche() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsKey) ?? false;
  }

  static Future<void> marquerCommeAffiche() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, true);
  }

  /// Pour tests / démo : réaffiche le guide au prochain démarrage.
  static Future<void> reinitialiser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  static Future<void> afficherSiPremierLancement(BuildContext context) async {
    if (await aDejaEteAffiche()) return;
    if (!context.mounted) return;
    await showDocumentationDialog(
      context,
      cible: DocumentationCible.choixMode,
      bienvenue: true,
    );
    await marquerCommeAffiche();
  }
}
