import '../pages/duree_parse.dart';

/// Paramètres atelier (saisie) sérialisables pour scénarios / exercices.
class AtelierSnapshot {
  const AtelierSnapshot({
    required this.nbOperations,
    required this.nbJobs,
    required this.nbMachines,
    required this.operationDurations,
    required this.jobSequences,
    required this.machineEligibilities,
    required this.machineNormalKw,
    required this.machineIdleKw,
    this.machineNames,
  });

  final int nbOperations;
  final int nbJobs;
  final int nbMachines;
  final List<String> operationDurations;
  final List<String> jobSequences;
  final List<String> machineEligibilities;
  final List<String> machineNormalKw;
  final List<String> machineIdleKw;
  final List<String>? machineNames;

  Map<String, dynamic> toRequestPayload({String regle = 'COMPARAISON'}) {
    final dureesOp = <String, double>{};
    for (var i = 0; i < nbOperations; i++) {
      final raw = i < operationDurations.length ? operationDurations[i] : '10';
      dureesOp[i.toString()] = parseDureeMinutes(raw, defaut: 10);
    }
    final dataJobs = List.generate(nbJobs, (i) {
      return {
        'id': i,
        'nom': 'Job $i',
        'sequence': i < jobSequences.length ? jobSequences[i] : '0,1,2',
      };
    });
    double parseKw(String s, {double defaut = 50}) {
      final t = s.trim().replaceAll(',', '.');
      return double.tryParse(t) ?? defaut;
    }

    return {
      'regle': regle,
      'jobs': dataJobs,
      'durees_operations': dureesOp,
      'nb_machines': nbMachines,
      'machines_eligibles': List.generate(
        nbMachines,
        (i) => i < machineEligibilities.length ? machineEligibilities[i] : '',
      ),
      'consommation_kw_machine': List.generate(
        nbMachines,
        (i) => parseKw(i < machineNormalKw.length ? machineNormalKw[i] : '50'),
      ),
      'consommation_kw_machine_normale': List.generate(
        nbMachines,
        (i) => parseKw(i < machineNormalKw.length ? machineNormalKw[i] : '50'),
      ),
      'consommation_kw_machine_idle': List.generate(
        nbMachines,
        (i) => parseKw(i < machineIdleKw.length ? machineIdleKw[i] : '20', defaut: 20),
      ),
    };
  }

  static AtelierSnapshot fromRequest(Map<String, dynamic> request) {
    final jobs = (request['jobs'] as List?)?.cast<Map>() ?? const [];
    final durs = (request['durees_operations'] as Map?)?.cast<String, dynamic>() ?? const {};
    final elig = (request['machines_eligibles'] as List?)?.map((e) => '$e').toList() ?? const [];
    final normalKw =
        (request['consommation_kw_machine_normale'] as List?)?.map((e) => '$e').toList() ??
        (request['consommation_kw_machine'] as List?)?.map((e) => '$e').toList() ??
        const [];
    final idleKw =
        (request['consommation_kw_machine_idle'] as List?)?.map((e) => '$e').toList() ?? const [];
    final nbMachines = (request['nb_machines'] as num?)?.toInt() ?? elig.length;

    final opDurs = <String>[];
    for (var i = 0; i < durs.length; i++) {
      opDurs.add('${durs['$i'] ?? durs[i] ?? 10}');
    }
    if (opDurs.isEmpty && durs.isNotEmpty) {
      final keys = durs.keys.map((k) => int.tryParse('$k') ?? 0).toList()..sort();
      for (final k in keys) {
        opDurs.add('${durs['$k'] ?? durs[k]}');
      }
    }

    final sequences = <String>[];
    for (var i = 0; i < jobs.length; i++) {
      final row = jobs[i];
      sequences.add('${row['sequence'] ?? '0,1,2'}');
    }

    return AtelierSnapshot(
      nbOperations: opDurs.isNotEmpty ? opDurs.length : 3,
      nbJobs: jobs.isNotEmpty ? jobs.length : sequences.length,
      nbMachines: nbMachines > 0 ? nbMachines : elig.length,
      operationDurations: opDurs.isNotEmpty ? opDurs : const ['10', '10', '10'],
      jobSequences: sequences.isNotEmpty ? sequences : const ['0,1,2'],
      machineEligibilities: elig.isNotEmpty ? elig : const ['0,1'],
      machineNormalKw: normalKw.isNotEmpty ? normalKw : List.filled(nbMachines, '50'),
      machineIdleKw: idleKw.isNotEmpty ? idleKw : List.filled(nbMachines, '20'),
    );
  }
}
