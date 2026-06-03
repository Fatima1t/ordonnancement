# Guide de présentation — Explication du code

**Projet :** Ordonnancement FJSP · Flutter + Python Flask  
**Usage :** soutenance, jury technique, démo commentée

---

## 1. Phrase d’ouverture (20 secondes)

> Le projet est découpé en **deux parties** : une **interface Flutter** qui collecte les données et affiche les résultats, et un **backend Python** qui exécute la simulation et le calcul d’énergie. La communication passe par **JSON** sur une route unique : `POST /ordonnancer`. Le **classement** des règles est calculé **côté Flutter** à partir des métriques renvoyées par le serveur.

---

## 2. Schéma du flux de données

```mermaid
sequenceDiagram
  participant U as Utilisateur
  participant H as home.dart
  participant API as ordonnancer_api.dart
  participant F as app.py
  participant S as fjspcalcules.py
  participant C as comparison_sort.dart

  U->>H: Saisie atelier + Lancer comparaison
  H->>API: POST JSON (request)
  API->>F: /ordonnancer
  F->>S: simulate_fjsp (x9 si COMPARAISON)
  S-->>F: makespan, gantt, audit
  F-->>API: JSON comparaison[]
  API-->>H: data
  H->>C: normMinMax + score pondéré
  C-->>U: Classement (ComparisonResultsPage)
```

| Couche | Responsabilité |
|--------|----------------|
| **Python** | Simulation du planning, Gantt, makespan, kWh, pic |
| **Dart (Flutter)** | Interface, validation saisie, **score et classement** |

---

## 3. Arborescence utile

```
ordonnacement/
├── lib/
│   ├── main.dart                      # Point d’entrée, AppSettings.init()
│   ├── api_config.dart                # URL par défaut (plateforme)
│   ├── pages/
│   │   ├── comparison_mode_page.dart  # Étape 1 : choix du mode
│   │   ├── home.dart                  # Étape 2 : saisie atelier
│   │   ├── comparison_weights_page.dart
│   │   ├── comparison_rules_choice_page.dart
│   │   ├── comparison_page.dart       # Étape 3 : classement
│   │   ├── comparison_sort.dart       # ★ Logique score / tri
│   │   ├── results_page.dart
│   │   ├── audit_page.dart
│   │   ├── compare_two_rules_page.dart
│   │   ├── saisie_validation.dart
│   │   └── ...
│   ├── services/
│   │   ├── ordonnancer_api.dart       # ★ Appels HTTP
│   │   ├── app_settings.dart          # URL + timeout
│   │   └── scenarios_storage.dart
│   ├── models/
│   │   └── atelier_snapshot.dart      # ★ JSON atelier
│   ├── data/
│   │   ├── guided_exercises.dart
│   │   └── fiche_regles_data.dart
│   └── navigation/
│       └── comparaison_navigation.dart
├── Backend/
│   ├── app.py                         # ★ API REST
│   └── fjspcalcules.py                # ★ Simulation FJSP
└── test/
    ├── saisie_validation_test.dart
    └── indicateur_consommation_energie_test.dart
```

**Fichiers ★ à connaître par cœur pour le jury.**

---

## 4. Backend Python

### 4.1 `Backend/app.py` — porte d’entrée

| Élément | Rôle |
|---------|------|
| `Flask` + `CORS` | Serveur local ; autorise les requêtes depuis Flutter (web / mobile) |
| `POST /ordonnancer` | Unique endpoint métier |
| `regle == "COMPARAISON"` | Boucle sur 9 règles → liste `comparaison` |
| Sinon | Une règle → `makespan`, `gantt`, `audit` |
| `except ValueError` | Saisie invalide → `{"erreur": "..."}` HTTP 400 |

**À dire :** « `app.py` parse la requête, délègue à `fjspcalcules`, formate le JSON. Pas d’algorithme lourd ici. »

### 4.2 `Backend/fjspcalcules.py` — cœur métier

#### Préparation

| Fonction | Rôle |
|----------|------|
| `normaliser_durees` | Dict des durées par type d’opération |
| `_parse_sequence` | `"0,1,2"` → `[(0, d0), (1, d1), (2, d2)]` |
| `_parse_eligible_machines` | Par machine : ensemble des types d’op. autorisés |
| `build_jobs_from_request` | Assemble jobs + éligibilités |

#### `simulate_fjsp` — algorithme principal

Boucle **événementielle** (heuristique, pas optimisation globale) :

1. Tant que tous les jobs ne sont pas terminés.
2. Pour chaque job, prendre la **prochaine** opération si une machine est **éligible**.
3. Calculer date de début = `max(job_ready, machine_free)`.
4. Garder les candidats au **temps de début minimal** (`min_st`).
5. Trier ces candidats avec `_cle_regle(rule, ...)` → FIFO, SPT, MWKR, etc.
6. Placer la première opération ; mettre à jour `job_next`, `job_ready`, `machine_free`.
7. Ajouter une barre `GanttBar` au planning.
8. Fin : **makespan** = `max(end)` sur le Gantt.

**À dire :** « À chaque décision, on choisit une opération selon une règle de priorité, comme en atelier avec des règles de dispatching classiques. »

#### Après simulation

| Fonction | Rôle |
|----------|------|
| `calculer_audit` | kWh par machine (actif + idle), utilisation % |
| `parallelisme_maximal` | Pic d’opérations en parallèle |
| `signature_planning` | Empreinte du Gantt (règles au même résultat) |

### 4.3 Règles implémentées

`FIFO`, `LIFO`, `SPT`, `LPT`, `MWKR`, `LWKR`, `MOPNR`, `EDD`, `RANDOM`  
→ logique de tri dans `_cle_regle` lors du choix dans `layer`.

---

## 5. Frontend Flutter

### 5.1 Démarrage

**`lib/main.dart`**

```dart
await AppSettings.init();
runApp(const MyApp());
```

Charge URL personnalisée et timeout avant toute requête.

### 5.2 Parcours = fichiers (ordre de navigation)

| Étape | Fichier | Code clé |
|-------|---------|----------|
| 1. Mode | `comparison_mode_page.dart` | `ComparaisonNavigation.routeVersSaisie` |
| 2. Saisie | `home.dart` | `_buildRequestPayload`, `_lancerSimulation` |
| 2b. Validation | `saisie_validation.dart` | `erreurSequenceJob`, `erreurSpecialitesMachine` |
| 2c. Snapshot | `atelier_snapshot.dart` | `toRequestPayload()` / `fromRequest()` |
| 3. HTTP | `ordonnancer_api.dart` | `ordonnancer()`, `simulerRegle()` |
| 4. Poids | `comparison_weights_page.dart` | Curseurs → `poidsTemps`, `poidsEnergie`, `poidsPic` |
| 5. Règles | `comparison_rules_choice_page.dart` | `filtrerLignesParRegles` |
| 6. Classement | `comparison_page.dart` | Affiche tableau trié |
| 6b. Score | `comparison_sort.dart` | `calculerDetailScore`, `normMinMax` |
| 7. Détail | `results_page.dart` | KPI + `IndicateurConsommationEnergie` |
| 8. Audit | `audit_page.dart` | Gantt, camemberts, histogramme |

### 5.3 `comparison_sort.dart` — classement (souvent questionné)

```text
Pour chaque règle r dans comparaison[] :
  makespan(r), energie(r), pic(r)

Bornes sur toutes les règles :
  min/max makespan, min/max energie, min/max pic

Norme : C = (valeur - min) / (max - min)   → 0 = meilleur, 1 = pire

Score(r) = w1*C1 + w2*C2 + w3*C3

Tri : score croissant (plus bas = meilleur)
```

**Pourquoi côté Flutter ?**  
Le serveur fournit des **faits** objectifs. Les **poids** (0–5) sont une préférence utilisateur ; la formule de fusion est côté client.

Fonctions à citer :

- `normMinMax`
- `calculerDetailScore`
- `trierComparaisonPourObjectif`
- `libelleScorePondere`

### 5.4 Services

| Fichier | Rôle |
|---------|------|
| `ordonnancer_api.dart` | `POST /ordonnancer`, gestion erreurs, timeout |
| `app_settings.dart` | Persistance URL + délai (SharedPreferences) |
| `scenarios_storage.dart` | Scénarios nommés (max 30) |

### 5.5 Outils pédagogiques

| Fichier | Rôle |
|---------|------|
| `outils_pedagogiques_page.dart` | Hub navigation |
| `guided_exercises.dart` | Données TP verrouillées |
| `home.dart` + `guidedExercise` | `AbsorbPointer` si atelier verrouillé |
| `fiche_regles_page.dart` | Affiche `fiche_regles_data.dart` |
| `compare_two_rules_page.dart` | 2× `simulerRegle` + `GanttCompact` |

---

## 6. Exemple JSON

### Requête (comparaison)

```json
{
  "regle": "COMPARAISON",
  "nb_machines": 3,
  "jobs": [
    { "id": 0, "nom": "Job 0", "sequence": "0,1,2" }
  ],
  "durees_operations": { "0": 25, "1": 5, "2": 18 },
  "machines_eligibles": ["0,1", "1,2", "0,2"],
  "consommation_kw_machine_normale": [120, 30, 80],
  "consommation_kw_machine_idle": [40, 10, 25]
}
```

### Réponse (extrait)

```json
{
  "comparaison": [
    {
      "nom": "FIFO",
      "makespan": 120.5,
      "energie": 45.2,
      "parallelisme_max": 2,
      "planning_signature": "..."
    }
  ]
}
```

---

## 7. Validation (double filet)

| Niveau | Fichier | Comportement |
|--------|---------|--------------|
| Client | `saisie_validation.dart` | Format `0,1,2` ; op. ∈ [0, N-1] |
| Client | `home.dart` → `_validerEntrees()` | Bloque avant POST |
| Serveur | `fjspcalcules.py` | `ValueError` si type d’op. invalide |
| Serveur | `app.py` | HTTP 400 + message |

**Spécialités machines :** numéros = **types d’opération**, pas numéros de machines.

---

## 8. Script oral « tour du code » (2 minutes)

> Je commence par **main.dart** : chargement des réglages réseau.  
> L’utilisateur ouvre **comparison_mode_page**, choisit Temps, Équilibre ou Énergie, puis **home.dart** où les champs alimentent un **AtelierSnapshot**. Au clic sur « Lancer la comparaison », **OrdonnancerApi** envoie le JSON à **app.py**.  
> Si la règle est COMPARAISON, le serveur appelle neuf fois **simulate_fjsp** dans **fjspcalcules.py**. Cette fonction place les opérations une par une selon FIFO, SPT, MWKR, etc., et produit le makespan et le Gantt. Chaque run alimente aussi **calculer_audit** pour les kWh.  
> La réponse JSON revient dans Flutter ; **comparison_sort.dart** applique la normalisation min-max et le score pondéré. **comparison_page.dart** affiche le tableau ; un clic ouvre **results_page** puis **audit_page** pour le Gantt détaillé.  
> Les scénarios sauvegardés passent par **scenarios_storage** ; les TP par **guided_exercises**. C’est la chaîne complète.

---

## 9. Questions jury — réponses courtes

| Question | Réponse |
|----------|---------|
| Où est implémenté FIFO ? | Tri de `layer` via `_cle_regle` dans `simulate_fjsp` |
| Où est le Gantt ? | `List[GanttBar]` en Python ; rendu dans `audit_page.dart` |
| Optimisation ou heuristique ? | **Heuristique** de dispatching, pas PL ni métaheuristique |
| Pourquoi Python + Flutter ? | Calcul scientifique / proto rapide côté serveur ; UI riche multiplateforme |
| Où est l’énergie ? | `calculer_audit` (kW actif + idle × temps) |
| Tests automatisés ? | `test/saisie_validation_test.dart`, `test/indicateur_consommation_energie_test.dart` |
| Fichier le plus volumineux ? | `home.dart` (UI saisie) ; algo = `fjspcalcules.py` |

---

## 10. Fiche mémo une page

```
main.dart
  → ComparisonModePage
  → HomePage
       → AtelierSnapshot.toRequestPayload()
       → OrdonnancerApi.ordonnancer()
            → app.py (/ordonnancer)
                 → fjspcalcules.simulate_fjsp()
       → ComparisonWeightsPage
       → ComparisonRulesChoicePage
       → ComparisonResultsPage
            → comparison_sort.dart (score)
       → ResultsPage → AuditPage
```

---

## 11. Pièges à éviter en soutenance

- Ne pas lire le code ligne par ligne.
- Ne pas dire « l’application optimise » → dire « **compare des heuristiques** ».
- Ne pas confondre spécialités machines et numéros de machines.
- Si une fonction est inconnue : « hors flux principal ; le cœur est `simulate_fjsp` + `comparison_sort` ».

---

## 12. Lancer le projet (démo)

```bash
# Terminal 1 — Backend
cd Backend
py main.py

# Terminal 2 — Flutter
flutter run
```

Réglages app : IP du PC si téléphone réel (ex. `192.168.1.x:5000`).

---

*Document généré pour la présentation du projet Ordonnancement FJSP.*
