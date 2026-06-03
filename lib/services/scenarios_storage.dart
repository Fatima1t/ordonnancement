import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Scénario atelier nommé (sans résultat de simulation).
class SavedScenario {
  const SavedScenario({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.request,
  });

  final String id;
  final String name;
  final String createdAt;
  final Map<String, dynamic> request;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'created_at': createdAt,
        'request': request,
      };

  factory SavedScenario.fromJson(Map<String, dynamic> json) {
    return SavedScenario(
      id: '${json['id']}',
      name: '${json['name']}',
      createdAt: '${json['created_at']}',
      request: Map<String, dynamic>.from((json['request'] as Map?) ?? {}),
    );
  }
}

abstract final class ScenariosStorage {
  static const String _key = 'saved_scenarios_v1';
  static const int _maxCount = 30;

  static Future<List<SavedScenario>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => SavedScenario.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(SavedScenario scenario) async {
    final list = await loadAll();
    final without = list.where((s) => s.id != scenario.id).toList();
    final updated = [scenario, ...without];
    if (updated.length > _maxCount) {
      updated.removeRange(_maxCount, updated.length);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(updated.map((s) => s.toJson()).toList()),
    );
  }

  static Future<void> delete(String id) async {
    final list = await loadAll();
    final updated = list.where((s) => s.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    if (updated.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(
        _key,
        jsonEncode(updated.map((s) => s.toJson()).toList()),
      );
    }
  }
}
