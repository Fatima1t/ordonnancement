import 'package:flutter/foundation.dart';


class ApiConfig {
  ApiConfig._(); // Constructeur privé pour empêcher l'instanciation

  static const int port = 5000;
  static const String? overrideHost = null; 

  static String get defaultBaseUrl {
    if (overrideHost != null && overrideHost!.trim().isNotEmpty) {
      return 'http://${overrideHost!.trim()}:$port';
    }


    if (kIsWeb) {
      return 'http://127.0.0.1:$port'; 
    }


    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // 10.0.2.2 est l'alias spécial pour accéder au "localhost" du PC depuis l'émulateur Android
        return 'http://10.0.2.2:$port';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:$port';
      default:
        return 'http://127.0.0.1:$port';
    }
  }
}