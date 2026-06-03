import 'package:flutter/material.dart';

import '../api_config.dart';
import '../services/app_settings.dart';
import '../services/ordonnancer_api.dart';
import '../theme/app_theme.dart';
import '../widgets/about_app.dart';

/// URL du serveur, test de connexion, délai HTTP.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _urlController;
  late double _timeout;
  bool _testing = false;
  String? _testMessage;
  bool? _testOk;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: AppSettings.instance.customBaseUrl ?? '');
    _timeout = AppSettings.instance.timeoutSeconds.toDouble();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    await AppSettings.save(
      customBaseUrl: _urlController.text,
      timeoutSeconds: _timeout.round(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Réglages enregistrés.')),
    );
    setState(() {});
  }

  Future<void> _tester() async {
    setState(() {
      _testing = true;
      _testMessage = null;
      _testOk = null;
    });
    await _enregistrer();
    final result = await OrdonnancerApi.testerConnexion();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testOk = result.ok;
      _testMessage = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final defaut = ApiConfig.defaultBaseUrl;
    final actif = AppSettings.instance.baseUrl;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Réglages'),
        actions: appBarActionsWithAbout(const []),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Connexion au serveur Python (Flask). Sur un téléphone réel, indiquez l’IP du PC '
            '(ex. 192.168.1.32:5000), pas 127.0.0.1.',
            style: TextStyle(color: AppPalette.slate600, height: 1.45),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              labelText: 'URL du serveur (vide = défaut)',
              hintText: defaut,
              helperText: 'Actuellement utilisé : $actif',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Text('Délai requête : ${_timeout.round()} s', style: const TextStyle(fontWeight: FontWeight.w600)),
          Slider(
            value: _timeout,
            min: 10,
            max: 120,
            divisions: 22,
            label: '${_timeout.round()} s',
            onChanged: (v) => setState(() => _timeout = v),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _testing ? null : _tester,
            icon: _testing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppPalette.slate950),
                  )
                : const Icon(Icons.wifi_tethering_rounded),
            label: Text(_testing ? 'Test en cours…' : 'Tester la connexion'),
          ),
          if (_testMessage != null) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _testOk == true ? Icons.check_circle : Icons.error_outline,
                  color: _testOk == true ? AppPalette.emerald600 : AppPalette.rose600,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_testMessage!, style: const TextStyle(height: 1.4))),
              ],
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () async {
              _urlController.clear();
              await AppSettings.save(customBaseUrl: '', timeoutSeconds: _timeout.round());
              if (mounted) setState(() {});
            },
            child: const Text('Réinitialiser l’URL (défaut plateforme)'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _enregistrer,
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}
