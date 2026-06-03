import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_settings.dart';

/// Appels HTTP vers le backend Flask.
class OrdonnancerApi {
  OrdonnancerApi._();

  static Uri _uri(String path) => Uri.parse('${AppSettings.instance.baseUrl}$path');

  static Duration get _timeout =>
      Duration(seconds: AppSettings.instance.timeoutSeconds);

  /// Vérifie que le serveur répond (404 acceptable = serveur joignable).
  static Future<({bool ok, String message})> testerConnexion() async {
    try {
      final response = await http.get(_uri('/')).timeout(_timeout);
      if (response.statusCode < 500) {
        return (ok: true, message: 'Serveur joignable (${response.statusCode}) — ${AppSettings.instance.baseUrl}');
      }
      return (ok: false, message: 'Erreur serveur HTTP ${response.statusCode}');
    } catch (e) {
      return (ok: false, message: 'Connexion impossible : $e');
    }
  }

  static Future<Map<String, dynamic>> ordonnancer(Map<String, dynamic> request) async {
    final response = await http
        .post(
          _uri('/ordonnancer'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(request),
        )
        .timeout(_timeout);

    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      data = null;
    }

    if (data == null) {
      throw OrdonnancerException(
        'Réponse non JSON (code ${response.statusCode}). Vérifiez l’URL dans Réglages.',
      );
    }
    if (response.statusCode != 200 || data.containsKey('erreur')) {
      throw OrdonnancerException(
        data['erreur']?.toString() ?? 'HTTP ${response.statusCode}',
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> simulerRegle(
    Map<String, dynamic> requestBase, {
    required String regle,
  }) async {
    final payload = Map<String, dynamic>.from(requestBase)
      ..['regle'] = regle
      ..remove('regles_comparaison');
    return ordonnancer(payload);
  }
}

class OrdonnancerException implements Exception {
  OrdonnancerException(this.message);
  final String message;
  @override
  String toString() => message;
}
