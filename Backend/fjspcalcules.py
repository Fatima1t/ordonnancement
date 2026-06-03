from __future__ import annotations

import math
import random
import re
from dataclasses import dataclass
from typing import Any, Dict, List, Optional, Sequence, Set, Tuple

JobOps = List[Tuple[int, float]]  
Eligible = List[Set[int]]


_EPS_ST = 1e-5

def _date_echeance_job(jobs_payload: Sequence[Dict[str, Any]], j: int) -> float:
    if j < 0 or j >= len(jobs_payload):
        return float(j)
    raw = jobs_payload[j].get("due_date")
    if raw is None:
        return float(j)
    try:
        return float(raw)
    except (TypeError, ValueError):
        return float(j)
#Récupérer proprement la date limite d'un job pour savoir lequel est le plus urgent.
# Quand il n’y a pas de vraie date, le programme utilise l’ordre du job comme priorité.

def normaliser_durees(donnees: Any, defaut: float = 10.0) -> Dict[str, float]:
    if not isinstance(donnees, dict):
        return {}
    out: Dict[str, float] = {}
    for k, v in donnees.items():
        key = str(k)
        try:
            if isinstance(v, str):
                v = v.replace(",", ".").strip()
            x = float(v)
        except (TypeError, ValueError):
            x = defaut
        if x < 0:
            x = 0.0
        out[key] = x
    return out
# nettoyage #configuration

def resume_planning(jobs_ops: Sequence[JobOps], makespan: float, nb_machines: int) -> Dict[str, Any]:
    total_work = sum(d for ops in jobs_ops for _, d in ops)
    n_ops = sum(len(ops) for ops in jobs_ops)
    m = max(1, int(nb_machines))
    return {
        "somme_durees_operations": round(total_work, 2),
        "nombre_operations": n_ops,
        "borne_inf_machines_identiques": round(total_work / m, 2) if total_work > 0 else 0.0,
        "makespan": round(float(makespan), 2),
    }
# l'exemple du sac dans la boite
#output 

def resume_depuis_requete(
    jobs_payload: Sequence[Dict[str, Any]],
    durees_operations: Any,
    makespan: float,
    nb_machines: int,
) -> Dict[str, Any]:
    d = normaliser_durees(durees_operations)
    jobs_ops = [_parse_sequence(j.get("sequence", ""), d) for j in jobs_payload]
    return resume_planning(jobs_ops, makespan, nb_machines)
#le reçoit des données saisie par l'utilisateur 

@dataclass
class GanttBar:
    job: int
    op_index: int
    op_type: int
    machine: int
    start: float
    end: float

    def to_dict(self) -> Dict[str, Any]:
        return {
            "job": self.job,
            "op_index": self.op_index,
            "op_type": self.op_type,
            "machine": self.machine,
            "start": round(self.start, 2),
            "end": round(self.end, 2),
            "label": f"J{self.job}-O{self.op_type}",
        }
#transformer la liste en dictionnaire 

def _types_operations_valides(durees: Dict[str, float]) -> set:
    types = set()
    for k in durees:
        try:
            types.add(int(float(k)))
        except (TypeError, ValueError):
            pass
    return types


def _parse_sequence(
    seq: Any,
    durees: Dict[str, float],
    defaut_duree: float = 10.0,
    job_index: Optional[int] = None,
) -> JobOps:
    if not seq:
        return []
    s = str(seq).strip()
    s = re.sub(r"(?<=\d)\.(?=\d)", ",", s)
    parts = [x.strip() for x in s.split(",") if x.strip()]
    if not parts:
        label = f"Job {job_index}" if job_index is not None else "Séquence"
        raise ValueError(f"{label} : au moins une opération est requise (ex. 0,1,2).")
    valid_types = _types_operations_valides(durees)
    out: JobOps = []
    for p in parts:
        try:
            k = int(float(p))
        except ValueError as exc:
            label = f"Job {job_index}" if job_index is not None else "Séquence"
            raise ValueError(f"{label} : valeur « {p} » invalide. Format attendu : 0,1,2") from exc
        if valid_types and k not in valid_types:
            label = f"Job {job_index}" if job_index is not None else "Séquence"
            tri = sorted(valid_types)
            raise ValueError(
                f"{label} : type d'opération {k} invalide. "
                f"Utilisez uniquement {tri[0]} à {tri[-1]} ({len(tri)} opération(s))."
            )
        key = str(k)
        if key in durees:
            dur = float(durees[key])
        elif p in durees:
            dur = float(durees[p])
        else:
            dur = defaut_duree
        if dur < 0:
            dur = 0.0
        out.append((k, dur))
    return out


def _parse_eligible_machines(nb_machines, machines_eligibles, all_op_types):
    m = max(1, int(nb_machines))
    if not machines_eligibles or len(machines_eligibles) < m:
        full = set(all_op_types)
        return [set(full) for _ in range(m)]
    elig = []
    tri_ops = sorted(all_op_types)
    for i in range(m):
        raw = machines_eligibles[i] if i < len(machines_eligibles) else ""
        s = str(raw).strip()
        if not s:
            elig.append(set(all_op_types))
            continue
        ops = set()
        rejetes = []
        for x in s.replace(";", ",").split(","):
            x = x.strip()
            if not x:
                continue
            try:
                v = int(float(x))
            except ValueError:
                rejetes.append(x)
                continue
            if all_op_types and v not in all_op_types:
                rejetes.append(v)
            else:
                ops.add(v)
        if rejetes:
            plage = f"{tri_ops[0]} à {tri_ops[-1]}" if tri_ops else "—"
            raise ValueError(
                f"Machine {i} : valeur(s) {rejetes} invalide(s). "
                f"Les numéros sont des types d'opération ({plage}), pas des numéros de machine."
            )
        elig.append(ops if ops else set(all_op_types))
    return elig



def _travail_restant(jobs_ops: Sequence[JobOps], job_next: Sequence[int], j: int) -> float:
    return sum(d for _, d in jobs_ops[j][job_next[j] :]) 
#Elle sert à calculer combien de temps de travail il reste à faire pour un job précise

def _cle_regle(
    rule: str,
    j: int,
    dur: float,
    restant: float,
    job_ops: Sequence[JobOps],
    next_idx: int,
    rng: random.Random,
    due_j: float,
) -> Tuple[float, ...]:
    r = rule.upper()
    ops_left = len(job_ops[j]) - next_idx

    if r == "LIFO":
        return (-float(j), float(dur))
    if r == "SPT":
        return (float(dur), float(restant), float(j))
    if r == "LPT":
        return (-float(dur), -float(restant), float(j))
    if r == "MWKR":
        return (-float(restant), float(j))
    if r == "LWKR":
        return (float(restant), float(j))
    if r == "MOPNR":
        return (-float(ops_left), float(j))
    if r == "EDD":
        return (float(due_j), float(j), float(dur))
    if r == "RANDOM":
        return (rng.random(), float(j))

    return (float(j), float(dur)) #configuration


def _rng_pour_regle(rule: str) -> random.Random:
    r = str(rule).upper()
    if r == "RANDOM":
        return random.Random()
    # Seed fixe pour garder des résultats reproductibles
    # sur les règles déterministes.
    return random.Random(0)

def simulate_fjsp(
    jobs_payload: Sequence[Dict[str, Any]],
    durees_operations: Any,
    nb_machines: int,
    rule: str,
    machines_eligibles: Optional[Sequence[str]] = None,
) -> Tuple[float, List[GanttBar]]:
    durees_operations = normaliser_durees(durees_operations)
    jobs_ops: List[JobOps] = [_parse_sequence(j.get("sequence", ""), durees_operations) for j in jobs_payload]
    #_parse_sequence() convertit la chaîne de caractères en liste de tuples (op_type, durée) Pour chaque job :
    #récupère "sequence" du job
    #la transforme en liste d’opérations (type, durée)

    if not jobs_ops or sum(len(ops) for ops in jobs_ops) == 0:
        return 0.0, []#Vérification vide

    all_types: Set[int] = {k for ops in jobs_ops for k, _ in ops} #récupère tous les types d’opérations présents
    elig = _parse_eligible_machines(nb_machines, machines_eligibles, all_types) #quelles machines peuvent faire quelles opérations
    m_count = len(elig) #nombre de machines

    job_next = [0] * len(jobs_ops)#Quelle est la prochaine opération à faire pour chaque job
    job_ready = [0.0] * len(jobs_ops)#Quand est-ce que le job est prêt à commencer ?
    machine_free = [0.0] * m_count #Quand est-ce que la machine est libre ?
    gantt: List[GanttBar] = []#Liste des opérations dans le planning
    rng = _rng_pour_regle(rule)# Le générateur de hasard pour la règle choisie

    while not all(job_next[j] >= len(jobs_ops[j]) for j in range(len(jobs_ops))):#Tant que tous les jobs ne sont pas terminés
        candidates = []#Liste des opérations candidates
        for j in range(len(jobs_ops)):#Pour chaque job
            i = job_next[j]#Index de la prochaine opération
            if i >= len(jobs_ops[j]):#Si la prochaine opération est la dernière → skip
                continue #si job terminé → skip
            op_type, dur = jobs_ops[j][i]#Type et durée de l'opération
            for mi in range(m_count):#Pour chaque machine
                if op_type not in elig[mi]:#Si la machine ne peut pas faire l'opération → skip
                    continue
                st = max(job_ready[j], machine_free[mi])#Date de début de l'opération
                en = st + dur#Date de fin de l'opération
                candidates.append((st, en, j, i, mi, dur, op_type))#Ajouter l'opération à la liste des candidates

        if not candidates:#Si aucune opération candidate → erreur interne du programme
            raise ValueError("Problème infaisable : aucune machine éligible.")

        min_st = min(c[0] for c in candidates)#Date de début de l'opération la plus proche
        layer = [
            c#Liste des opérations candidates
            for c in candidates
            if math.isclose(c[0], min_st, rel_tol=1e-12, abs_tol=1e-7)#Si la date de début de l'opération est quasiment égale à la date de début de l'opération la plus proche → skip
        ]
        if not layer:#Si aucune opération candidate → erreur interne du programme
            raise RuntimeError("Couche de décision vide (erreur numérique sur les dates de début).")

        layer.sort(
            key=lambda c: (#Trier les opérations candidates par date de début
                *_cle_regle(
                    rule,
                    c[2],#Index du job
                    c[5],
                    _travail_restant(jobs_ops, job_next, c[2]),#Temps restant pour le job
                    jobs_ops,
                    c[3],#Index de la prochaine opération
                    rng,
                    _date_echeance_job(jobs_payload, c[2]),#Date d'échéance du job
                ),
                c[4],#Index de la machine
            )
        )

        st, en, j, op_index, mi, dur, op_type = layer[0]#Date de début, date de fin, index du job, index de la prochaine opération, index de la machine, durée de l'opération, type de l'opération
        gantt.append(GanttBar(job=j, op_index=op_index, op_type=op_type, machine=mi, start=st, end=en))
        job_next[j] += 1#Prochaine opération pour le job
        job_ready[j] = en#Date de fin du job
        machine_free[mi] = en#Date de fin de la machine

    n_attendu = sum(len(ops) for ops in jobs_ops)#Nombre d'opérations attendues dans le planning
    if len(gantt) != n_attendu:#Si le nombre d'opérations dans le planning est différent du nombre d'opérations attendues → erreur interne du programme
        raise RuntimeError(
            f"Incohérence interne du planning : {len(gantt)} opérations placées pour {n_attendu} attendues."
        )

    c_max = max((b.end for b in gantt), default=0.0)#Date de fin de la dernière opération
    return c_max, gantt#Retourner le makespan et le planning


def energie_kwh(makespan_minutes: float, kw: float = 2.0) -> float:
    return round(makespan_minutes * kw / 60.0, 4)


def parallelisme_maximal(gantt: Sequence[GanttBar]) -> int: #Nombre maximal d’opérations en cours au même instant (pic de charge).
    if not gantt:
        return 0
    events: List[Tuple[float, int]] = [] #préparer une liste vide pour stocker les événements (date de début, date de fin)
    for b in gantt:
        events.append((float(b.start), 1))#Ajouter l'événement de début de l'opération
        events.append((float(b.end), -1))#Ajouter l'événement de fin de l'opération
    events.sort(key=lambda x: (x[0], x[1]))#Trier les événements par date de début
    cur = 0#Nombre d'opérations en cours
    best = 0#Nombre maximal d'opérations en cours
    for _, d in events:
        cur += d
        best = max(best, cur)
    return int(best) 
#output

def calculer_audit(
    jobs_payload: Sequence[Dict[str, Any]],
    gantt: Sequence[GanttBar],
    makespan: float,
    nb_machines: int,
    consommation_kw_par_machine: Optional[Sequence[float]] = None,
    consommation_idle_kw_par_machine: Optional[Sequence[float]] = None,
) -> Dict[str, Any]:
    m = max(1, int(nb_machines))
    cmax = float(makespan)
    busy_by_machine = [0.0] * m #préparer une liste vide pour stocker le temps occupé par chaque machine
    completion_by_job: Dict[int, float] = {} #préparer un dictionnaire vide pour stocker la date de fin de chaque job

    for bar in gantt:
        dur = max(0.0, float(bar.end) - float(bar.start)) #calculer la durée de l'opération
        if 0 <= bar.machine < m:
            busy_by_machine[bar.machine] += dur
        completion_by_job[bar.job] = max(completion_by_job.get(bar.job, 0.0), float(bar.end))#mettre à jour la date de fin de chaque job

    utilisation = []#préparer une liste vide pour stocker l'utilisation de chaque machine
    for i in range(m):
        rate = 0.0 if cmax <= 0 else (busy_by_machine[i] / cmax) * 100.0#calculer l'utilisation de la machine
        utilisation.append(
            {
                "machine": i,#index de la machine
                "busy_time": round(busy_by_machine[i], 2),#temps occupé par la machine
                "utilisation_pct": round(rate, 2),#utilisation de la machine en pourcentage
            }
        )

    flow_times = list(completion_by_job.values())#liste des dates de fin de chaque job
    avg_flow = sum(flow_times) / len(flow_times) if flow_times else 0.0

    tardiness_values: List[float] = []#préparer une liste vide pour stocker les latences de chaque job
    for idx, job in enumerate(jobs_payload):
        due = job.get("due_date")#date d'échéance du job
        c_j = completion_by_job.get(idx, 0.0)
        if due is None:
            tardiness_values.append(0.0)#si la date d'échéance est nulle, ajouter 0 à la liste
            continue
        try:
            d_j = float(due)#convertir la date d'échéance en nombre flottant
        except (TypeError, ValueError):
            d_j = c_j
        tardiness_values.append(max(0.0, c_j - d_j))#ajouter la latence du job à la liste

    avg_tardiness = (
        sum(tardiness_values) / len(tardiness_values) if tardiness_values else 0.0#calculer la latence moyenne
    )

    total_busy = sum(busy_by_machine)#calculer le temps occupé par toutes les machines
    kw_values: List[float] = []#préparer une liste vide pour stocker la consommation de chaque machine      
    idle_kw_values: List[float] = []#préparer une liste vide pour stocker la consommation de chaque machine en idle
    for i in range(m):
        try:
            kw = float(consommation_kw_par_machine[i]) if consommation_kw_par_machine is not None and i < len(consommation_kw_par_machine) else 50.0#convertir la consommation de la machine en nombre flottant
        except (TypeError, ValueError):
            kw = 50.0#si la consommation est nulle, ajouter 0 à la liste
        if kw < 0:
            kw = 0.0#si la consommation est négative, la rendre positive
        kw_values.append(kw)
        try:
            idle_kw = float(consommation_idle_kw_par_machine[i]) if consommation_idle_kw_par_machine is not None and i < len(consommation_idle_kw_par_machine) else 20.0#convertir la consommation de la machine en nombre flottant
        except (TypeError, ValueError):
            idle_kw = 20.0#si la consommation est nulle, ajouter 0 à la liste
        if idle_kw < 0:
            idle_kw = 0.0#si la consommation est négative, la rendre positive
        idle_kw_values.append(idle_kw)

    energie_par_machine = []#préparer une liste vide pour stocker la consommation de chaque machine
    machine_pic = None#préparer une variable vide pour stocker la machine avec la consommation maximale
    max_kwh = -1.0
    total_active_energy = 0.0#calculer la consommation active totale
    total_idle_energy = 0.0#calculer la consommation idle totale
    for i in range(m):
        busy_time = busy_by_machine[i]#calculer le temps occupé par la machine
        idle_time = max(0.0, cmax - busy_time)#calculer le temps idle par la machine
        active_kwh = busy_time * kw_values[i] / 60.0#calculer la consommation active par la machine
        idle_kwh = idle_time * idle_kw_values[i] / 60.0#calculer la consommation idle par la machine    
        kwh = active_kwh + idle_kwh#calculer la consommation totale par la machine
        row = {
            "machine": i,#index de la machine
            "busy_time": round(busy_time, 2),#temps occupé par la machine
            "idle_time": round(idle_time, 2),#temps idle par la machine
            "kw": round(kw_values[i], 4),#consommation de la machine en kW
            "normal_kw": round(kw_values[i], 4),#consommation de la machine en kW normal
            "idle_kw": round(idle_kw_values[i], 4),#consommation de la machine en kW idle
            "active_energy_kwh": round(active_kwh, 4),
            "idle_energy_kwh": round(idle_kwh, 4),#consommation de la machine en kWh idle
            "energy_kwh": round(kwh, 4),#consommation de la machine en kWh totale
        }
        energie_par_machine.append(row)#ajouter la consommation de la machine à la liste
        total_active_energy += active_kwh#ajouter la consommation active à la liste
        total_idle_energy += idle_kwh#ajouter la consommation idle à la liste       
        if kwh > max_kwh:
            max_kwh = kwh#mettre à jour la machine avec la consommation maximale
            machine_pic = row

    total_energy = sum(x["energy_kwh"] for x in energie_par_machine)#calculer la consommation totale

    return {
        "avg_flow_time": round(avg_flow, 2),#temps moyen de flow
        "avg_tardiness": round(avg_tardiness, 2),#latence moyenne
        "total_busy_time": round(total_busy, 2),#temps occupé par toutes les machines
        "machine_utilisation": utilisation,#utilisation de chaque machine
        "energy_by_machine": energie_par_machine,#consommation de chaque machine
        "active_energy_kwh": round(total_active_energy, 4),#consommation active totale
        "idle_energy_kwh": round(total_idle_energy, 4),#consommation idle totale
        "total_energy_kwh": round(total_energy, 4),
        "peak_machine_energy": machine_pic,#machine avec la consommation maximale
    }
#output

def build_jobs_from_request(
    jobs: Sequence[Dict[str, Any]],
    durees_operations: Dict[str, float],
    nb_machines: int,
    machines_eligibles: Optional[Sequence[str]],
) -> Tuple[List[JobOps], Eligible]:
    jobs_ops = [
        _parse_sequence(j.get("sequence", ""), durees_operations, job_index=idx)
        for idx, j in enumerate(jobs)
    ]
    #récupère "sequence" du job
    #la transforme en liste d’opérations (type, durée)
    all_types = {k for ops in jobs_ops for k, _ in ops}
    elig = _parse_eligible_machines(nb_machines, machines_eligibles, all_types)#quelles machines peuvent faire quelles opérations
    return jobs_ops, elig#retourner la liste d’opérations (type, durée) et les machines éligibles       


def signature_planning(gantt: Sequence[GanttBar]) -> str:       #Retourne une chaîne de caractères qui représente le planning.
    if not gantt:
        return ""
    parts: List[str] = []#préparer une liste vide pour stocker les parties du planning
    for b in sorted(gantt, key=lambda x: (x.machine, x.start, x.end, x.job, x.op_index)):
        parts.append(
            f"M{int(b.machine)}|J{int(b.job)}|I{int(b.op_index)}|"
            f"{float(b.start):.4f}-{float(b.end):.4f}"
        )
    return ";".join(parts)#retourner la chaîne de caractères qui représente le planning.
