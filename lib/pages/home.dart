import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/guided_exercises.dart';
import '../models/atelier_snapshot.dart';
import '../navigation/comparaison_navigation.dart';
import '../services/app_settings.dart';
import '../services/ordonnancer_api.dart';
import '../services/scenarios_storage.dart';
import '../theme/app_theme.dart';
import '../documentation/mode_documentation.dart';
import '../widgets/about_app.dart';
import '../widgets/app_widgets.dart';
import 'comparison_three_modes_page.dart';
import 'saisie_validation.dart';
import 'history_page.dart';
import 'objectif_planification.dart';
import 'results_page.dart';
import 'scenarios_page.dart';

const EdgeInsets _kFieldContentPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 20);

const BoxConstraints _kPrefixIconConstraints = BoxConstraints(minWidth: 48, minHeight: 48);

class _ScenarioPreset {
  const _ScenarioPreset({
    required this.label,
    required this.nbOperations,
    required this.nbJobs,
    required this.nbMachines,
    required this.operations,
    required this.jobs,
    required this.machineEligibilities,
    required this.machineNormalKw,
    required this.machineIdleKw,
  });

  final String label;
  final int nbOperations;
  final int nbJobs;
  final int nbMachines;
  final List<String> operations;
  final List<String> jobs;
  final List<String> machineEligibilities;
  final List<String> machineNormalKw;
  final List<String> machineIdleKw;
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.objectifComparaison,
    this.historyEntryToLoad,
    this.guidedExercise,
  });

  /// Mode choisi sur la première page (étape 1).
  final ObjectifPlanification? objectifComparaison;

  final Map<String, dynamic>? historyEntryToLoad;

  /// TP : atelier verrouillé + consignes affichées.
  final GuidedExercise? guidedExercise;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int nbOperations = 3;
  int nbJobs = 3;
  int nbMachines = 4;
  bool isLoading = false;
  bool _showValidationErrors = false;
  ObjectifPlanification _objectif = ObjectifPlanification.equilibre;
  ObjectifPlanification? _fluxObjectif;
  bool _fluxTroisModes = false;
  List<Map<String, dynamic>> _history = const [];
  static const String _historyKey = 'ordonnancement_history_v1';

  late List<TextEditingController> opControllers;
  late List<TextEditingController> jobControllers;
  late List<TextEditingController> machineControllers;
  late List<TextEditingController> machineNamesControllers;
  late List<TextEditingController> machineKwControllers;
  late List<TextEditingController> machineIdleKwControllers;

  // Scénarios calibrés pour la comparaison : durées contrastées, gammes variées,
  // kW très différents par machine → arbitrage temps / énergie visible dans le classement.
  static const List<_ScenarioPreset> _presets = [
    _ScenarioPreset(
      label: 'Petit atelier',
      nbOperations: 3,
      nbJobs: 4,
      nbMachines: 3,
      operations: ['25', '5', '18'],
      jobs: ['0,1,2', '2,0,1', '1,2,0', '0,2,1'],
      machineEligibilities: ['0,1', '1,2', '0,2'],
      machineNormalKw: ['120', '30', '80'],
      machineIdleKw: ['40', '10', '25'],
    ),
    _ScenarioPreset(
      label: 'Moyen atelier',
      nbOperations: 4,
      nbJobs: 5,
      nbMachines: 4,
      operations: ['22', '6', '14', '10'],
      jobs: ['0,1,2,3', '3,0,1,2', '2,3,0,1', '1,2,3,0', '0,3,2,1'],
      machineEligibilities: ['0,1,2', '1,2,3', '0,2,3', '0,1,3'],
      machineNormalKw: ['110', '25', '85', '40'],
      machineIdleKw: ['38', '8', '28', '14'],
    ),
    _ScenarioPreset(
      label: 'Grand atelier',
      nbOperations: 5,
      nbJobs: 6,
      nbMachines: 5,
      operations: ['28', '5', '20', '8', '14'],
      jobs: ['0,1,2,3,4', '4,2,0,1,3', '3,1,4,0,2', '2,4,1,3,0', '1,0,3,4,2', '0,3,2,4,1'],
      machineEligibilities: ['0,1,2', '1,2,3', '2,3,4', '0,3,4', '0,1,4'],
      machineNormalKw: ['130', '18', '95', '40', '50'],
      machineIdleKw: ['45', '6', '32', '14', '16'],
    ),
  ];

  bool get _enFluxComparaison => _fluxObjectif != null || _fluxTroisModes;

  bool get _depuisPageMode => widget.objectifComparaison != null;

  bool get _atelierVerrouille => widget.guidedExercise != null;

  @override
  void initState() {
    super.initState();
    if (widget.objectifComparaison != null) {
      _fluxObjectif = widget.objectifComparaison;
      _objectif = widget.objectifComparaison!;
    }
    _initControllers();
    _loadHistory();
    final entry = widget.historyEntryToLoad;
    if (entry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadHistoryParams(entry);
      });
    }
    final ex = widget.guidedExercise;
    if (ex != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _appliquerSnapshot(ex.snapshot);
      });
    }
  }

  void _activerComparaisonTroisModes() {
    setState(() {
      _fluxTroisModes = true;
      _fluxObjectif = null;
    });
  }

  void _revenirModeUnique() {
    final mode = widget.objectifComparaison;
    if (mode == null) return;
    setState(() {
      _fluxTroisModes = false;
      _fluxObjectif = mode;
      _objectif = mode;
    });
  }

  void _annulerFluxComparaison() {
    if (_depuisPageMode) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _fluxObjectif = null;
      _fluxTroisModes = false;
    });
  }

  void _initControllers() {
    opControllers = List.generate(nbOperations, (i) => TextEditingController(text: '10'));
    jobControllers = List.generate(nbJobs, (i) => TextEditingController(text: '0,1,2'));
    machineControllers = List.generate(nbMachines, (i) => TextEditingController());
    machineNamesControllers = List.generate(
      nbMachines,
      (i) => TextEditingController(text: 'Machine $i'),//affiche la valeur de i
    );
    machineKwControllers = List.generate(
      nbMachines,
      (i) => TextEditingController(text: '50'),
    );
    machineIdleKwControllers = List.generate(
      nbMachines,
      (i) => TextEditingController(text: '20'),
    );
  }

  void _rebuildControllers() {
    for (final c in opControllers) {
      c.dispose();
    }
    for (final c in jobControllers) {
      c.dispose();
    }
    for (final c in machineControllers) {
      c.dispose();
    }
    for (final c in machineNamesControllers) {
      c.dispose();
    }
    for (final c in machineKwControllers) {
      c.dispose();
    }
    for (final c in machineIdleKwControllers) {
      c.dispose();
    }
    _initControllers();
  }
//supprime les controllers pour recevoir des nouvelles valeurs
  @override
  void dispose() {
    for (final c in opControllers) {
      c.dispose();
    }
    for (final c in jobControllers) {
      c.dispose();
    }
    for (final c in machineControllers) {
      c.dispose();
    }
    for (final c in machineNamesControllers) {
      c.dispose();
    }
    for (final c in machineKwControllers) {
      c.dispose();
    }
    for (final c in machineIdleKwControllers) {
      c.dispose();
    }
    super.dispose();
  }

  double? _tryParseNombre(String value) {
    final cleaned = value.trim().replaceAll(',', '.');//remplace les virgules par des points  
    if (cleaned.isEmpty) {
      return null;//si la valeur est vide, on retourne null
    }
    return double.tryParse(cleaned);//convertit la valeur en nombre flottant
  }

  String? _validerEntrees() {
    for (int i = 0; i < nbOperations; i++) {//vérifie si les durées d'opération sont valides
      final raw = opControllers[i].text.trim();//supprime les espaces au début et à la fin
      final parsed = _tryParseNombre(raw);//convertit la valeur en nombre flottant
      if (raw.isEmpty || parsed == null || parsed <= 0) {
        return 'Valeur invalide pour Op$i. Entre un nombre positif.';//si la valeur est vide ou null ou inférieure à 0, on retourne un message d'erreur
      }
    }

    for (int i = 0; i < nbMachines; i++) {
      final rawKw = machineKwControllers[i].text.trim();//supprime les espaces au début et à la fin
      final parsedKw = _tryParseNombre(rawKw);//convertit la valeur en nombre flottant
      if (rawKw.isEmpty || parsedKw == null || parsedKw < 0) {
        return 'Valeur kW (normal) invalide pour M$i. Entre un nombre >= 0.';
      }
      final rawIdle = machineIdleKwControllers[i].text.trim();//supprime les espaces au début et à la fin
      final parsedIdle = _tryParseNombre(rawIdle);//convertit la valeur en nombre flottant
      if (rawIdle.isEmpty || parsedIdle == null || parsedIdle < 0) {
        return 'Valeur kW (idle) invalide pour M$i. Entre un nombre >= 0.';
      }
    }

    for (int i = 0; i < nbJobs; i++) {
      final err = SaisieValidation.erreurSequenceJob(
        jobControllers[i].text,
        nbOperations: nbOperations,
        indexJob: i,
      );
      if (err != null) {
        return 'Job $i : $err';
      }
    }

    for (int i = 0; i < nbMachines; i++) {
      final err = SaisieValidation.erreurSpecialitesMachine(
        machineControllers[i].text,
        nbOperations: nbOperations,
        indexMachine: i,
      );
      if (err != null) {
        return 'Machine $i : $err';
      }
    }
    return null;
  }

  String? _errorOp(int i) {
    final raw = opControllers[i].text.trim();//supprime les espaces au début et à la fin
    final parsed = _tryParseNombre(raw);//convertit la valeur en nombre flottant
    if (raw.isEmpty || parsed == null || parsed <= 0) {
      return 'Nombre positif requis';
    }
    return null;
  }

  String? _errorKw(int i) {
    final rawKw = machineKwControllers[i].text.trim();//supprime les espaces au début et à la fin
    final parsedKw = _tryParseNombre(rawKw);//convertit la valeur en nombre flottant
    if (rawKw.isEmpty || parsedKw == null || parsedKw < 0) {
      return 'Nombre >= 0 requis';
    }
    return null;
  }

  String? _errorKwIdle(int i) {
    final raw = machineIdleKwControllers[i].text.trim();//supprime les espaces au début et à la fin
    final parsed = _tryParseNombre(raw);//convertit la valeur en nombre flottant  
    if (raw.isEmpty || parsed == null || parsed < 0) {
      return 'Nombre >= 0 requis';
    }
    return null;
  }

  String? _errorJobSequence(int i) {
    return SaisieValidation.erreurSequenceJob(
      jobControllers[i].text,
      nbOperations: nbOperations,
      indexJob: i,
    );
  }

  String? _errorMachineSpec(int i) {
    return SaisieValidation.erreurSpecialitesMachine(
      machineControllers[i].text,
      nbOperations: nbOperations,
      indexMachine: i,
    );
  }

  Widget? _statusIcon(String? error, String value) {
    if (!_showValidationErrors || error == null) return null;
    return const Icon(Icons.error_outline, color: AppPalette.rose600, size: 18);
  }

  String? _helperText(String? error, String value) {
    if (!_showValidationErrors) return null;
    return error;
  }

  void _appliquerPreset(_ScenarioPreset preset) {
    setState(() {//met à jour l'état de l'application
      nbOperations = preset.nbOperations;//met à jour le nombre d'opérations
      nbJobs = preset.nbJobs;//met à jour le nombre de jobs
      nbMachines = preset.nbMachines;//met à jour le nombre de machines
      _rebuildControllers();//rebuild les controllers
      for (int i = 0; i < nbOperations; i++) {//met à jour le texte des controllers
        opControllers[i].text = preset.operations[i];//met à jour le texte des controllers
      }
      for (int i = 0; i < nbJobs; i++) {//met à jour le texte des controllers
        jobControllers[i].text = preset.jobs[i];//met à jour le texte des controllers
      }
      for (int i = 0; i < nbMachines; i++) {//met à jour le texte des controllers
        machineControllers[i].text = preset.machineEligibilities[i];//met à jour le texte des controllers
        machineKwControllers[i].text = preset.machineNormalKw[i];//met à jour le texte des controllers
        machineIdleKwControllers[i].text = preset.machineIdleKw[i];//met à jour le texte des controllers
      }
      _showValidationErrors = false;//met à jour l'état des erreurs de validation
    });
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();//récupère les préférences de l'utilisateur
      final raw = prefs.getString(_historyKey);//récupère l'historique des entrées
      if (raw == null || raw.isEmpty) {//si l'historique est vide, on retourne
        return;//si l'historique est vide, on retourne
      }
      final decoded = jsonDecode(raw);//décode l'historique des entrées
      if (decoded is List) {
        setState(() {//met à jour l'état de l'application
          _history = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();//met à jour l'historique des entrées
        });
      }
    } on MissingPluginException {
      setState(() => _history = const []);//met à jour l'historique des entrées
    } catch (_) {
      // ignore invalid history payload//si l'historique des entrées est invalide, on retourne
    }
  }

  Future<void> _saveHistoryEntry({
    required String regle,//règle de la simulation
    required Map<String, dynamic> requestPayload,//payload de la requette
    required Map<String, dynamic> responsePayload,//payload de la réponse
  }) async {
    final entry = <String, dynamic>{
      'created_at': DateTime.now().toIso8601String(),//date de la simulation
      'regle': regle,
      'objectif': _objectif.name,//nom de l'objectif
      'request': requestPayload,//payload de la requette
      'response': responsePayload,//payload de la réponse
    };
    final updated = [entry, ..._history];//met à jour l'historique des entrées
    if (updated.length > 20) {
      updated.removeRange(20, updated.length);//supprime les entrées de l'historique des entrées  
    }
    setState(() => _history = updated);//met à jour l'historique des entrées
    try {
      final prefs = await SharedPreferences.getInstance();//récupère les préférences de l'utilisateur
      await prefs.setString(_historyKey, jsonEncode(updated));//enregistre l'historique des entrées
    } on MissingPluginException {
      // Ignore persistance locale si plugin non disponible temporairement.//si le plugin n'est pas disponible, on retourne
    }
  }

  void _appliquerSnapshot(AtelierSnapshot snap) {
    setState(() {
      nbOperations = snap.nbOperations;
      nbJobs = snap.nbJobs;
      nbMachines = snap.nbMachines;
      _rebuildControllers();
      for (var i = 0; i < nbOperations; i++) {
        opControllers[i].text =
            i < snap.operationDurations.length ? snap.operationDurations[i] : '10';
      }
      for (var i = 0; i < nbJobs; i++) {
        jobControllers[i].text = i < snap.jobSequences.length ? snap.jobSequences[i] : '0,1,2';
      }
      for (var i = 0; i < nbMachines; i++) {
        machineControllers[i].text =
            i < snap.machineEligibilities.length ? snap.machineEligibilities[i] : '';
        machineKwControllers[i].text =
            i < snap.machineNormalKw.length ? snap.machineNormalKw[i] : '50';
        machineIdleKwControllers[i].text =
            i < snap.machineIdleKw.length ? snap.machineIdleKw[i] : '20';
      }
      _showValidationErrors = false;
    });
  }

  void _loadHistoryParams(Map<String, dynamic> entry) {
    final request = (entry['request'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    _appliquerSnapshot(AtelierSnapshot.fromRequest(request));
  }

  AtelierSnapshot _snapshotCourant() {
    return AtelierSnapshot(
      nbOperations: nbOperations,
      nbJobs: nbJobs,
      nbMachines: nbMachines,
      operationDurations: List.generate(nbOperations, (i) => opControllers[i].text.trim()),
      jobSequences: List.generate(nbJobs, (i) => jobControllers[i].text.trim()),
      machineEligibilities: List.generate(nbMachines, (i) => machineControllers[i].text.trim()),
      machineNormalKw: List.generate(nbMachines, (i) => machineKwControllers[i].text.trim()),
      machineIdleKw: List.generate(nbMachines, (i) => machineIdleKwControllers[i].text.trim()),
    );
  }

  Map<String, dynamic> _buildRequestPayload(String regle) =>
      _snapshotCourant().toRequestPayload(regle: regle);

  Future<void> _enregistrerScenario() async {
    final erreur = _validerEntrees();
    if (erreur != null) {
      setState(() => _showValidationErrors = true);
      _afficherErreur(erreur);
      return;
    }
    final controller = TextEditingController();
    final nom = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enregistrer le scénario'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nom (ex. Examen L3)',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (nom == null || nom.isEmpty || !mounted) return;
    await ScenariosStorage.save(
      SavedScenario(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: nom,
        createdAt: DateTime.now().toIso8601String(),
        request: _buildRequestPayload('COMPARAISON'),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Scénario « $nom » enregistré.')),
    );
  }

  Future<void> _chargerScenario() async {
    final request = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute<Map<String, dynamic>>(builder: (_) => const ScenariosPage()),
    );
    if (request == null || !mounted) return;
    _appliquerSnapshot(AtelierSnapshot.fromRequest(request));
  }

  void _openHistoryResult(Map<String, dynamic> entry) {
    final response = (entry['response'] as Map?)?.cast<String, dynamic>();
    if (response == null) {
      _afficherErreur('Entrée d\'historique invalide.');
      return;
    }
    final regle = '${entry['regle'] ?? ''}';
    if (regle == 'COMPARAISON') {
      final request = (entry['request'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      final payload = <String, dynamic>{...response, 'request_payload': request};
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ComparisonThreeModesPage(data: payload),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ResultsPage(data: response, objectif: _objectif),
      ),
    );
  }

  Future<void> _openHistoryPage() async {
    final action = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => const HistoryPage(historyKey: _historyKey),
      ),
    );
    await _loadHistory();
    if (action == null) {
      return;
    }
    final type = action['type']?.toString();
    final rawEntry = action['entry'];
    if (rawEntry is! Map) {
      return;
    }
    final entry = Map<String, dynamic>.from(rawEntry);
    if (type == 'load_params') {
      _loadHistoryParams(entry);
      return;
    }
    if (type == 'open_result') {
      _openHistoryResult(entry);
    }
  }

  Future<void> _lancerSimulation(String regle) async {
    final erreurValidation = _validerEntrees();
    if (erreurValidation != null) {
      setState(() => _showValidationErrors = true);
      _afficherErreur(erreurValidation);
      return;
    }
    setState(() => _showValidationErrors = false);

    if (regle == 'COMPARAISON' && nbJobs > 1) {
      final sequences = jobControllers.map((c) => c.text.trim()).toSet();
      if (sequences.length == 1) {
        final continuer = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Gammes identiques'),
            content: const Text(
              'Tous vos jobs ont la même gamme opératoire. Le simulateur risque de '
              'donner le même résultat pour toutes les règles, donc le classement ne changera pas.\n\n'
              'Conseil : chargez le scénario « Petit atelier » (menu Scénarios) puis relancez la comparaison, '
              'ou modifiez les séquences '
              '(ex. Job 0 : 0,1,2 · Job 1 : 1,0,2 · Job 2 : 2,1,0).',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Modifier')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continuer')),
            ],
          ),
        );
        if (continuer != true || !mounted) {
          return;
        }
      }
    }

    setState(() => isLoading = true);
    FocusManager.instance.primaryFocus?.unfocus();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) {
      return;
    }
    final requestPayload = _buildRequestPayload(regle);

    try {
      final data = await OrdonnancerApi.ordonnancer(requestPayload);

      if (!mounted) {
        return;
      }
      await _saveHistoryEntry(
        regle: regle,
        requestPayload: requestPayload,
        responsePayload: data,
      );
      if (!mounted) {
        return;
      }

      if (regle == 'COMPARAISON') {
        if (data['comparaison'] is! List) {
          _afficherErreur('Réponse comparaison invalide.');
          return;
        }
        final payload = <String, dynamic>{...data, 'request_payload': requestPayload};
        if (!mounted) return;
        if (_fluxTroisModes) {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ComparisonThreeModesPage(data: payload),
            ),
          );
        } else if (_fluxObjectif != null) {
          Navigator.push<void>(
            context,
            ComparaisonNavigation.routeVersCalcul(
              data: payload,
              objectif: _fluxObjectif!,
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ComparisonThreeModesPage(data: payload),
            ),
          );
        }
      } else {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ResultsPage(data: data, objectif: _objectif),
          ),
        );
      }
    } on OrdonnancerException catch (e) {
      if (mounted) _afficherErreur(e.message);
    } catch (e) {
      if (mounted) {
        _afficherErreur(
          '$e — Vérifie le serveur (${AppSettings.instance.baseUrl}) dans Réglages.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _afficherErreur(String msg) {
    showAppSnackBar(context, msg, isError: true);
  }

  String get _libelleModeChoisi {
    if (_fluxTroisModes) return 'Les 3 modes (temps · équilibre · énergie)';
    return _fluxObjectif?.libelleCourt ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _enFluxComparaison
            ? AppBarModeTitle(
                pageTitle: 'Données atelier',
                modeLabel: _libelleModeChoisi,
                accentColor: _couleurModeActif(context),
              )
            : const Text('Ordonnancement FJSP'),
        actions: appBarActionsWithAbout(
          about: AppAboutButton(
            cible: _enFluxComparaison
                ? (_fluxTroisModes
                    ? DocumentationCible.troisModes
                    : switch (_fluxObjectif) {
                        ObjectifPlanification.temps => DocumentationCible.temps,
                        ObjectifPlanification.equilibre => DocumentationCible.equilibre,
                        ObjectifPlanification.energie => DocumentationCible.energie,
                        null => DocumentationCible.application,
                      })
                : DocumentationCible.application,
            objectif: _fluxObjectif,
          ),
          [
          if (_enFluxComparaison && _depuisPageMode)
            IconButton(
              tooltip: _fluxTroisModes ? 'Revenir au mode unique' : 'Changer de mode',
              onPressed: () {
                if (_fluxTroisModes) {
                  _revenirModeUnique();
                } else {
                  Navigator.pop(context);
                }
              },
              icon: Icon(_fluxTroisModes ? Icons.looks_one_rounded : Icons.swap_horiz_rounded),
            ),
          if (_enFluxComparaison)
            IconButton(
              tooltip: 'Annuler la comparaison',
              onPressed: _annulerFluxComparaison,
              icon: const Icon(Icons.close_rounded),
            ),
          IconButton(
            tooltip: 'Mes scénarios',
            onPressed: _atelierVerrouille ? null : _chargerScenario,
            icon: const Icon(Icons.bookmark_rounded),
          ),
          IconButton(
            tooltip: 'Enregistrer le scénario',
            onPressed: _atelierVerrouille ? null : _enregistrerScenario,
            icon: const Icon(Icons.save_rounded),
          ),
          IconButton(
            tooltip: 'Historique',
            onPressed: _openHistoryPage,
            icon: const Icon(Icons.history_rounded),
          ),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (widget.guidedExercise != null) _bandeauExercice(widget.guidedExercise!),
          if (!_enFluxComparaison) ...[
            const AppHeroBanner(
              title: 'Atelier flexible',
              subtitle: 'Saisissez votre FJSP, puis lancez une comparaison ou une simulation.',
            ),
            const SizedBox(height: 16),
          ],
          AbsorbPointer(
            absorbing: _atelierVerrouille,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          AppSectionCard(
            title: 'Configuration',
            icon: Icons.tune,
            child: Column(
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    AppStepCounter(
                      label: 'Opérations',
                      value: nbOperations,
                      enabled: !_atelierVerrouille,
                      onChanged: (v) {
                        setState(() {
                          nbOperations = v;
                          _rebuildControllers();
                        });
                      },
                    ),
                    AppStepCounter(
                      label: 'Jobs',
                      value: nbJobs,
                      enabled: !_atelierVerrouille,
                      onChanged: (v) {
                        setState(() {
                          nbJobs = v;
                          _rebuildControllers();
                        });
                      },
                    ),
                    AppStepCounter(
                      label: 'Machines',
                      value: nbMachines,
                      enabled: !_atelierVerrouille,
                      onChanged: (v) {
                        setState(() {
                          nbMachines = v;
                          _rebuildControllers();
                        });
                      },
                    ),
                    PopupMenuButton<_ScenarioPreset>(
                      enabled: !_atelierVerrouille,
                      onSelected: _appliquerPreset,
                      itemBuilder: (context) => _presets
                          .map((p) => PopupMenuItem<_ScenarioPreset>(value: p, child: Text(p.label)))
                          .toList(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppPalette.slate50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppPalette.slate200),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.layers_outlined, size: 18, color: AppPalette.slate900),
                            SizedBox(width: 8),
                            Text('Scénarios', style: TextStyle(fontWeight: FontWeight.w600)),
                            Icon(Icons.arrow_drop_down, color: AppPalette.slate600),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(nbMachines, (i) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: machineNamesControllers[i],
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'M$i nom',
                              contentPadding: _kFieldContentPadding,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: machineKwControllers[i],
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'M$i kW (normal)',
                              hintText: 'ex: 50',
                              contentPadding: _kFieldContentPadding,
                              errorText: _showValidationErrors ? _errorKw(i) : null,
                              helperText: _helperText(_errorKw(i), machineKwControllers[i].text),
                              suffixIcon: _statusIcon(_errorKw(i), machineKwControllers[i].text),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: machineIdleKwControllers[i],
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'M$i kW (idle)',
                              hintText: 'ex: 20',
                              contentPadding: _kFieldContentPadding,
                              errorText: _showValidationErrors ? _errorKwIdle(i) : null,
                              helperText: _helperText(_errorKwIdle(i), machineIdleKwControllers[i].text),
                              suffixIcon: _statusIcon(_errorKwIdle(i), machineIdleKwControllers[i].text),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppSectionCard(
            title: 'Données atelier',
            icon: Icons.edit_note,
            child: Column(
              children: [
                ExpansionTile(
                  title: const Text('Durées par type d\'opération'),
                  subtitle: const Text(
                    'Tu peux utiliser la virgule ou le point (ex. 5,5 ou 5.5).',
                    style: TextStyle(fontSize: 12),
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(nbOperations, (i) {
                        return SizedBox(
                          width: 130,
                          child: TextField(
                            controller: opControllers[i],
                            onChanged: (_) => setState(() {}),
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 15, height: 1.45),
                            decoration: InputDecoration(
                              labelText: 'Op$i',
                              contentPadding: _kFieldContentPadding,
                              errorText: _showValidationErrors ? _errorOp(i) : null,
                              helperText: _helperText(_errorOp(i), opControllers[i].text),
                              suffixIcon: _statusIcon(_errorOp(i), opControllers[i].text),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
                ExpansionTile(
                  title: const Text('Gammes des jobs'),
                  subtitle: const Text(
                    'Sépare chaque type par une virgule : 0,1,2,3',
                    style: TextStyle(fontSize: 12),
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  children: [
                    ...List.generate(nbJobs, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: jobControllers[i],
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 15, height: 1.45),
                          decoration: InputDecoration(
                            labelText: 'Job $i',
                            prefixIcon: const Icon(Icons.alt_route, size: 22),
                            prefixIconConstraints: _kPrefixIconConstraints,
                            contentPadding: _kFieldContentPadding,
                            errorText: _showValidationErrors ? _errorJobSequence(i) : null,
                            helperText: _helperText(_errorJobSequence(i), jobControllers[i].text),
                            suffixIcon: _statusIcon(_errorJobSequence(i), jobControllers[i].text),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                ExpansionTile(
                  title: const Text('Spécialités machines'),
                  subtitle: Text(
                    nbOperations <= 1
                        ? 'Types d’opération pour chaque machine (ex. 0)'
                        : 'Types d’opération par machine — numéros de 0 à ${nbOperations - 1} uniquement (ex. 0,1,2)',
                    style: const TextStyle(fontSize: 12),
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  children: [
                    ...List.generate(nbMachines, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: machineControllers[i],
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 15, height: 1.45),
                          decoration: InputDecoration(
                            labelText: machineNamesControllers[i].text,
                            prefixIcon: const Icon(Icons.precision_manufacturing, size: 22),
                            prefixIconConstraints: _kPrefixIconConstraints,
                            contentPadding: _kFieldContentPadding,
                            errorText: _showValidationErrors ? _errorMachineSpec(i) : null,
                            helperText: _helperText(_errorMachineSpec(i), machineControllers[i].text),
                            suffixIcon: _statusIcon(_errorMachineSpec(i), machineControllers[i].text),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
              ],
            ),
          ),
          if (!_enFluxComparaison) ...[
            const SizedBox(height: 12),
            AppSectionCard(
              title: 'Objectif simulation',
              subtitle: 'Pour une simulation d’une seule règle',
              icon: Icons.flag_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SegmentedButton<ObjectifPlanification>(
                    segments: const [
                      ButtonSegment<ObjectifPlanification>(
                        value: ObjectifPlanification.temps,
                        label: Text('Temps'),
                        icon: Icon(Icons.schedule, size: 18),
                      ),
                      ButtonSegment<ObjectifPlanification>(
                        value: ObjectifPlanification.equilibre,
                        label: Text('Équilibre'),
                        icon: Icon(Icons.balance, size: 18),
                      ),
                      ButtonSegment<ObjectifPlanification>(
                        value: ObjectifPlanification.energie,
                        label: Text('Énergie'),
                        icon: Icon(Icons.eco, size: 18),
                      ),
                    ],
                    selected: {_objectif},
                    onSelectionChanged: (s) {
                      setState(() => _objectif = s.first);
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(_objectif.description, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
          if (_enFluxComparaison) ...[
            const SizedBox(height: 24),
            _zoneActionsComparaison(context),
          ],
        ],
      ),
    );
  }

  Widget _zoneActionsComparaison(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: isLoading ? null : () => _lancerSimulation('COMPARAISON'),
          icon: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppPalette.slate950),
                )
              : const Icon(Icons.play_arrow_rounded),
          label: Text(
            isLoading
                ? 'Simulation en cours…'
                : _fluxTroisModes
                    ? 'Lancer la comparaison (3 modes)'
                    : 'Lancer la comparaison',
          ),
        ),
        if (_fluxObjectif != null && !_fluxTroisModes) ...[
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: isLoading ? null : _activerComparaisonTroisModes,
              icon: const Icon(Icons.view_column_rounded, size: 18),
              label: const Text('Voir aussi les 3 modes côte à côte'),
            ),
          ),
        ],
      ],
    );
  }

  Color _couleurModeActif(BuildContext context) {
    if (_fluxTroisModes) return AppPalette.slate800;
    final mode = _fluxObjectif;
    if (mode != null) return mode.couleurAccent(context);
    return AppPalette.amber500;
  }

  Widget _bandeauExercice(GuidedExercise ex) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.amber100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.amber400.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_rounded, size: 20, color: AppPalette.slate800),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ex.titre,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...ex.consignes.take(2).map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(c, style: const TextStyle(fontSize: 12, height: 1.4)),
            ),
          ),
          if (ex.consignes.length > 2)
            Text(
              '… ${ex.consignes.length - 2} consigne(s) dans Exercices guidés',
              style: const TextStyle(fontSize: 11, color: AppPalette.slate600),
            ),
        ],
      ),
    );
  }
}
