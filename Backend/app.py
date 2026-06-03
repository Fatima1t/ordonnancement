from flask import Flask, request, jsonify
from flask_cors import CORS

from fjspcalcules import (
    calculer_audit,
    energie_kwh,
    normaliser_durees,
    parallelisme_maximal,
    resume_depuis_requete,
    signature_planning,
    simulate_fjsp,
)


def _durees_pour_reponse(durees_operations) -> dict:
    d = normaliser_durees(durees_operations)

    def _cle_tri(k):
        s = str(k)
        try:
            return (0, int(s))
        except ValueError:
            return (1, s)

    return {str(k): round(float(v), 4) for k, v in sorted(d.items(), key=lambda kv: _cle_tri(kv[0]))}
#Elle prend les durées brutes, les nettoie, les arrondit pour que ce soit lisible, et les trie par ordre logique
app = Flask(__name__)
CORS(app)

REGLES_COMPARAISON = ("FIFO", "LIFO", "SPT", "LPT", "MWKR", "LWKR", "MOPNR", "EDD", "RANDOM")

def _entier_positif(v, defaut=1):#Retourne un entier positif.
    try:
        x = int(v)
        return x if x >= 1 else defaut
    except (TypeError, ValueError):
        return defaut#Retourne un entier positif.


def _consommation_kw_par_machine(valeur, nb_machines, defaut=50.0):#Retourne la consommation de kW par machine.
    m = max(1, int(nb_machines))#Retourne la consommation de kW par machine.
    if not isinstance(valeur, list):
        return [float(defaut)] * m#Retourne la consommation de kW par machine.  Si la valeur n'est pas une liste, retourner une liste de la valeur par défaut.
    out = []#préparer une liste vide pour stocker les consommations de kW par machine.
    for i in range(m):
        try:
            kw = float(valeur[i]) if i < len(valeur) else float(defaut)#Retourne la consommation de kW par machine.  Si l'index est plus petit que la longueur de la liste, retourner la valeur de la liste à l'index, sinon retourner la valeur par défaut.
        except (TypeError, ValueError):
            kw = float(defaut)#Retourne la consommation de kW par machine.  Si la valeur n'est pas un nombre, retourner la valeur par défaut.
        if kw < 0:
            kw = 0.0#Retourne la consommation de kW par machine.  Si la valeur est négative, retourner 0.
        out.append(kw)
    return out#Retourne la liste des consommations de kW par machine.


def _regles_comparaison_selectionnees(valeur):#Retourne les règles de comparaison sélectionnées.
    if not isinstance(valeur, list):
        return list(REGLES_COMPARAISON)#Retourne les règles de comparaison sélectionnées.  Si la valeur n'est pas une liste, retourner la liste des règles de comparaison.
    selection = []#préparer une liste vide pour stocker les règles de comparaison sélectionnées.        
    for item in valeur:
        nom = str(item or "").strip().upper()#Retourne la règle de comparaison sélectionnée.  Si la valeur n'est pas une chaîne de caractères, retourner une chaîne de caractères vide.
        if nom in REGLES_COMPARAISON and nom not in selection:
            selection.append(nom)#Ajouter la règle de comparaison sélectionnée à la liste.
    return selection or list(REGLES_COMPARAISON)#Retourne la liste des règles de comparaison sélectionnées.  Si la liste est vide, retourner la liste des règles de comparaison.
#Elle vérifie que le nombre de machines
@app.route("/ordonnancer", methods=["POST"])#Retourne le résultat de l'ordonnancement.
def calculer_ordonnancement():#Retourne le résultat de l'ordonnancement.
    donnees = request.get_json(silent=True) or {} #recupere les donnees de la requette post
    jobs = donnees.get("jobs", []) #recupere les jobs de la requette post#Retourne le résultat de l'ordonnancement.
    if not isinstance(jobs, list): #Retourne le résultat de l'ordonnancement.
        jobs = []
#Retourne le résultat de l'ordonnancement.
    durees_operations = donnees.get("durees_operations", {})
    if not isinstance(durees_operations, dict):#Retourne le résultat de l'ordonnancement.
        durees_operations = {}
#Retourne le résultat de l'ordonnancement.
    nb_machines = _entier_positif(donnees.get("nb_machines", 1), 1)#recuper lenombre de machines#Retourne le résultat de l'ordonnancement.
    regle = str(donnees.get("regle", "FIFO") or "FIFO")#recuper la regle#Retourne le résultat de l'ordonnancement.  
    machines_eligibles = donnees.get("machines_eligibles")#recuper les machines eligibles#Retourne le résultat de l'ordonnancement.
    consommation_kw_machine = _consommation_kw_par_machine(
        donnees.get("consommation_kw_machine_normale", donnees.get("consommation_kw_machine")),#Retourne le résultat de l'ordonnancement.
        nb_machines,
        50.0,
    )#Retourne le résultat de l'ordonnancement.
    consommation_idle_kw_machine = _consommation_kw_par_machine(
        donnees.get("consommation_kw_machine_idle"),#Retourne le résultat de l'ordonnancement.
        nb_machines,
        20.0,
    )#Retourne le résultat de l'ordonnancement.

    if not isinstance(machines_eligibles, list):#Retourne le résultat de l'ordonnancement.
        machines_eligibles = None#Retourne le résultat de l'ordonnancement.
    regles_comparaison = _regles_comparaison_selectionnees(donnees.get("regles_comparaison"))#Retourne le résultat de l'ordonnancement.

    try:
        if regle == "COMPARAISON":#Retourne le résultat de l'ordonnancement.
            comparaison = []#Retourne le résultat de l'ordonnancement.
            ms_ref = None#Retourne le résultat de l'ordonnancement.
            for nom in regles_comparaison:
                ms, gantt = simulate_fjsp(#Retourne le résultat de l'ordonnancement.    #Simuler l'ordonnancement avec la règle de comparaison.
                    jobs,
                    durees_operations,
                    nb_machines,
                    nom,
                    machines_eligibles,
                )
                if ms_ref is None:
                    ms_ref = ms#Retourne le résultat de l'ordonnancement.
                pic = parallelisme_maximal(gantt)
                audit = calculer_audit(#Retourne le résultat de l'ordonnancement.    #Calculer l'audit de l'ordonnancement.
                    jobs,
                    gantt,
                    ms,
                    nb_machines,
                    consommation_kw_machine,
                    consommation_idle_kw_machine,
                )
                comparaison.append({#Retourne le résultat de l'ordonnancement.
                    "nom": nom,
                    "makespan": round(ms, 2),
                    "energie": audit.get("total_energy_kwh", energie_kwh(ms)),
                    "parallelisme_max": pic,
                    "planning_signature": signature_planning(gantt),
                })
            resume_info = resume_depuis_requete(jobs, durees_operations, ms_ref, nb_machines)#Retourne le résultat de l'ordonnancement.
            return jsonify({#Retourne le résultat de l'ordonnancement.
                "comparaison": comparaison,
                "durees_utilisees": _durees_pour_reponse(durees_operations),
                "resume": resume_info,
            })

        # CAS B : Simulation d'une seule règle
        ms, gantt = simulate_fjsp(#Retourne le résultat de l'ordonnancement.    #Simuler l'ordonnancement avec la règle de comparaison.
            jobs,
            durees_operations,
            nb_machines,
            regle,
            machines_eligibles,
        )
        
        audit = calculer_audit(#Retourne le résultat de l'ordonnancement.    #Calculer l'audit de l'ordonnancement.
            jobs,
            gantt,
            ms,
            nb_machines,
            consommation_kw_machine,
            consommation_idle_kw_machine,
        )
        resume = resume_depuis_requete(jobs, durees_operations, ms, nb_machines)#Retourne le résultat de l'ordonnancement.
        pic = parallelisme_maximal(gantt)#Retourne le résultat de l'ordonnancement.

        return jsonify({
            "makespan": round(ms, 2),#Retourne le résultat de l'ordonnancement.
            "energie": audit.get("total_energy_kwh", energie_kwh(ms)),
            "parallelisme_max": pic,#Retourne le résultat de l'ordonnancement.
            "regle": regle,
            "audit": audit,#Retourne le résultat de l'ordonnancement.
            "resume": resume,#Retourne le résultat de l'ordonnancement. 
            "gantt": [bar.to_dict() for bar in gantt],#Retourne le résultat de l'ordonnancement.
            "durees_utilisees": _durees_pour_reponse(durees_operations),
        })

    except ValueError as e:
        return jsonify({"erreur": str(e)}), 400
    except Exception as e:
        return jsonify({"erreur": str(e)}), 500


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)