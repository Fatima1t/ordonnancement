import 'package:flutter/material.dart';

import 'pages/comparison_mode_page.dart';
import 'services/app_settings.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ordonnancement FJSP',
      theme: AppTheme.light,
      home: const ComparisonModePage(),
    );
  }
}
