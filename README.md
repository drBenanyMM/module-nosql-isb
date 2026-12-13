# Bases de données NoSQL — ISB

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 Intelligence Artificielle · Année universitaire 2026–2027  
**Volume horaire :** 39 h (CM : 18 h · TD : 9 h · TP : 9 h · Projet : 3 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  

[![GitHub](https://img.shields.io/badge/GitHub-module--nosql--isb-181717?logo=github)](https://github.com/drBenanyMM/module-nosql-isb)

---

## 1. Présentation et Objectifs d'Apprentissage

Ce dépôt constitue l'espace pédagogique officiel du module **Bases de données NoSQL**. Il centralise le support de référence, les cours magistraux, les fiches de travaux dirigés, les travaux pratiques, les jeux de données et les consignes du projet. Consultez-le et mettez-le à jour (`git pull`) avant chaque séance.

À l'issue de ce module, l'étudiant sera capable de :
1. **Expliquer les limites du modèle relationnel** face au passage à l'échelle, au décalage d'impédance et à la variété des données.
2. **Raisonner sur les systèmes distribués** : réplication, partitionnement (hachage cohérent), théorèmes **CAP** et **PACELC**, quorums et horloges vectorielles.
3. **Comparer les moteurs de stockage** (**B-arbres** vs **LSM-trees**) et leurs conséquences sur les performances en lecture/écriture.
4. **Choisir la famille NoSQL adaptée** à un besoin applicatif et justifier ce choix.
5. **Modéliser des données orientées documents, colonnes ou graphes** à partir des requêtes de l'application (*Query-Driven Modeling*).
6. **Écrire des requêtes complexes** avec Redis, le langage de requête et d'agrégation de **MongoDB**, **CQL** (Cassandra) et **Cypher** (Neo4j).
7. **Déployer et interroger ces systèmes dans des conteneurs Docker** et depuis **Python** (`redis`, `pymongo`, `cassandra-driver`, `neo4j`).
8. **Concevoir une architecture de persistance polyglotte**, incluant le stockage et la recherche de vecteurs (*embeddings*) pour des applications d'IA (RAG).

---

## 2. Démarrage Rapide (Environnement Docker & Données)

**Prérequis matériels et logiciels :** Un poste disposant d'au moins **8 Go de RAM**, Git, VS Code, Docker (ou Docker Desktop) et Python 3.10+.

* [Guide complet d'installation Docker & importation `mongoimport`](00-environnement/00_INSTALLATION_ET_IMPORT_DOCKER.md)
* [Guide d'installation PDF (macOS, Linux, WSL, Windows)](00-environnement/guide_installation_mongodb.pdf)
* [Configuration Docker Compose](00-environnement/docker-compose.yml)

### 2.1 Cloner le dépôt (une seule fois)
```bash
git clone [https://github.com/drBenanyMM/module-nosql-isb.git](https://github.com/drBenanyMM/module-nosql-isb.git)
cd module-nosql-isb
code .

```

### 2.2 Démarrer les conteneurs et importer les données

Depuis la racine du dépôt `module-nosql-isb` :

```bash
# 1. Démarrer MongoDB et Mongo-Express en arrière-plan
docker compose -f 00-environnement/docker-compose.yml up -d
docker compose -f 00-environnement/docker-compose.yml ps

# 2. Suivre la procédure d'importation détaillée dans 00-environnement/00_INSTALLATION_ET_IMPORT_DOCKER.md
# puis ouvrir le shell interactif mongosh :
docker exec -it isb-mongodb mongosh -u admin --authenticationDatabase admin -p

```

Dans `mongosh`, sélectionnez la base `isb` et vérifiez les collections chargées :

```javascript
use isb
show collections
db.restaurants.countDocuments() // Attendu : 25 359 documents
db.movies.countDocuments()      // Attendu : > 36 000 documents

```

---

## 3. Ressources Disponibles

### Support de Référence & Cours Magistraux (`cm/`)

| Ressource | Description | Accès |
| --- | --- | --- |
| **Support officiel complet** | Polycopié complet du module (CM, TD, TP, Projet, Annexes) | [PDF](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **CM 01 — Du relationnel au NoSQL** | Limites du relationnel, agrégats et les 4 familles NoSQL | [PDF](https://www.google.com/search?q=cm/CM01_Du_relationnel_au_NoSQL.pdf) |
| **CM 05.1 — Prérequis internes MongoDB** | Anatomie BSON, curseurs (`FindCursor`), *batching* et `.explain()` | [Markdown](https://www.google.com/search?q=cm/CM05_MongoDB_Documents_Requetes/01_PREREQUIS_INTERNES_CURSEURS_EXPLAIN.md) |
| **CM 05.2 — `find()`, filtres et projections** | Opérateurs de sélection, structures imbriquées, `$elemMatch`, `$slice` | [Markdown](https://www.google.com/search?q=cm/CM05_MongoDB_Documents_Requetes/02_COURS_FIND_FILTRES_ET_PROJECTIONS.md) |
| **CM 05.3 — CRUD, Agrégation, Index & Schéma** | Mises à jour atomiques, pipeline d'agrégation, règle ESR, `$jsonSchema` | [Markdown](https://www.google.com/search?q=cm/CM05_MongoDB_Documents_Requetes/03_COURS_CRUD_AGREGATION_INDEX_SCHEMA.md) |
| **Infographie MongoDB** | Synthèse visuelle du modèle document et des opérations | [Image PNG](https://www.google.com/search?q=cm/CM05_MongoDB_Documents_Requetes/Infographie_MongoDB.png) |

### Travaux Pratiques (`tp/`)

| Ressource | Description | Accès |
| --- | --- | --- |
| **TP 1.1 — Pratique `find()`, tri & pagination** | Exercices guidés et corrigés sur `restaurants` et `movies` | [Markdown](https://www.google.com/search?q=tp/TP1_Redis_et_MongoDB/01_PRATIQUE_FIND_TRI_PAGINATION.md) |
| **TP 1.2 — Pratique opérateurs & tableaux** | Exercices guidés sur `$in`, `$regex`, `$elemMatch`, `$all`, `$size`, `$slice` | [Markdown](https://www.google.com/search?q=tp/TP1_Redis_et_MongoDB/02_PRATIQUE_OPERATEURS_ET_TABLEAUX.md) |
| **TP 1 — Travail à faire (Rendu)** | Énoncé des exercices à réaliser et rendre | [Markdown](https://www.google.com/search?q=tp/TP1_Redis_et_MongoDB/TP1_A_FAIRE.md) |
| **Corrections TP 1** | Scripts de référence commentés | [Dossier](https://www.google.com/search?q=tp/TP1_Redis_et_MongoDB/corrections/) |

---

## 4. Planning Officiel des Séances (S1 à S23 — 39 h)

| Séances | Type | Chapitre / Thème | Ressources associées |
| --- | --- | --- | --- |
| **S1** | CM | **Ch. 1** — Du relationnel au NoSQL | [CM01](https://www.google.com/search?q=cm/CM01_Du_relationnel_au_NoSQL.pdf) |
| **S2 – S3** | CM | **Ch. 2** — Bases de données distribuées (CAP, PACELC, quorums) | [Support PDF (p. 7)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S4** | TD | **TD 1** — Relationnel ou NoSQL ? Dénormalisation et CAP | [Support PDF (p. 45)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S5** | CM | **Ch. 3** — Stockage et indexation (B-arbres vs LSM-trees) | [Support PDF (p. 13)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S6** | TD | **TD 2** — Partitionnement, quorums, horloges et LSM | [Support PDF (p. 47)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S7** | CM | **Ch. 4** — Bases clé-valeur : Redis | [Support PDF (p. 17)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S8 – S9** | CM | **Ch. 5** — Bases orientées documents : MongoDB | [Parcours CM05](https://www.google.com/search?q=cm/CM05_MongoDB_Documents_Requetes/) |
| **S10** | TD | **TD 3** — Modélisation et requêtes MongoDB | [Support PDF (p. 49)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S11** | TP | **TP 1** — Redis et MongoDB : premiers pas (3 h) | [Dossier TP1](https://www.google.com/search?q=tp/TP1_Redis_et_MongoDB/) |
| **S12** | CM | **Ch. 6** — MongoDB distribué (Replica Set & Sharding) | [Support PDF (p. 27)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S13** | TP | **TP 2** — MongoDB : agrégation, index et réplication (3 h) | [Support PDF (p. 63)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S14 – S15** | CM | **Ch. 7** — Bases orientées colonnes : Cassandra | [Support PDF (p. 31)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S16** | TD | **TD 4** — Modélisation Cassandra | [Support PDF (p. 51)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S17** | CM | **Ch. 8** — Bases orientées graphes : Neo4j | [Support PDF (p. 35)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S18** | TD | **TD 5** — Modélisation de graphes et Cypher | [Support PDF (p. 53)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S19** | TP | **TP 3** — Cassandra et Neo4j (3 h) | [Support PDF (p. 65)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S20** | CM | **Ch. 9** — Choisir et combiner : persistance polyglotte et bases vectorielles | [Support PDF (p. 39)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S21** | TD | **TD 6** — Étude de cas : architecture polyglotte et recherche vectorielle | [Support PDF (p. 55)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |
| **S22 – S23** | Projet | Lancement, suivi et **Soutenances du Projet** | [Dossier Projet](https://www.google.com/search?q=projet/) · [Support PDF (p. 69)](https://www.google.com/search?q=cm/Support_Cours_NoSQL_ISB_2026-2027.pdf) |

---

## 5. Modalités d'Évaluation

Conformément au guide du cours (`Support_Cours_NoSQL_ISB_2026-2027.pdf`, pp. iii–iv) :

* **Contrôle continu (20 %) :** Comptes rendus des trois séances de Travaux Pratiques (**TP 1**, **TP 2** et **TP 3**).
* **Projet applicatif en binôme (30 %) :** Conception et réalisation d'une application à persistance polyglotte (au moins deux systèmes NoSQL, volume $\ge 1$ million d'éléments, déploiement Docker Compose, benchmarks) — code, rapport (10 pages max.) et soutenance avec démonstration en direct.
* **Examen final (50 %) :** Épreuve écrite de 2 heures (documents non autorisés, sujet type disponible en Annexe B du support officiel).

---

## 6. Jeux de Données (`data/`)

| Dataset | Emplacement | Volumétrie attendue | Usage pédagogique |
| --- | --- | --- | --- |
| **ISB** | [`data/isb/`](https://www.google.com/search?q=data/isb/) (`etudiants.json`, `modules.json`, `professeurs.json`) | Collections académiques | Modélisation, jointures `$lookup` et préparation à l'examen (Annexe B.3) |
| **Restaurants** | [`data/restaurants.json`](https://www.google.com/search?q=data/restaurants.json) | **25 359** documents | Filtres imbriqués, tableaux (`grades`), `$elemMatch`, `$slice` |
| **Movies** | [`data/movies.json`](https://www.google.com/search?q=data/movies.json) | **> 36 000** documents | Opérateurs d'ensemble (`$all`, `$size`), tris, pagination et indexation |

---

## 7. Clients MongoDB et Architecture d'Accès

| Type de client | Outil / Exemple | Usage recommandé |
| --- | --- | --- |
| **CLI (Shell interactif)** | `mongosh` | Administration, prototypage rapide de requêtes et `.explain()` |
| **Interface Web** | `mongo-express` (`http://localhost:8081`) | Inspection visuelle rapide des bases et collections |
| **GUI Desktop** | MongoDB Compass | Exploration graphique des schémas, constructeur visuel de pipelines |
| **Programme / API** | Python (`pymongo`) | Chargement massif, scripts reproductibles et applications IA |

---

## 8. Travail Hebdomadaire avec Git et Méthode de Rendu

### 8.1 Synchronisation avant chaque séance

Depuis la racine du dépôt `module-nosql-isb` :

```bash
git status
git pull --ff-only origin main

```

Créez votre répertoire de travail personnel (ignoré par Git afin d'éviter tout conflit lors des mises à jour du cours) :

```bash
mkdir -p mes_reponses

```

*Note : Un dossier ignoré par Git n'est pas sauvegardé sur le dépôt distant ; pensez à conserver une sauvegarde personnelle de vos scripts.*

### 8.2 Méthode de travail et écriture de scripts `.js`

Pour chaque exercice : **comprendre la question $\rightarrow$ prédire le résultat $\rightarrow$ écrire la requête $\rightarrow$ exécuter $\rightarrow$ observer et justifier** (notamment via `.explain("executionStats")`).

Lorsque vous rédigez un fichier `.js` destiné à être exécuté en mode non interactif (`mongosh < mon_script.js`), remplacez les commandes shell interactives `use` et `show` par leurs équivalents JavaScript standard :

```javascript
const db = db.getSiblingDB("isb");
printjson(db.getCollectionNames());

```

---

## 9. Sécurité et Bonnes Pratiques

* **Identifiants pédagogiques :** Les mots de passe locaux du TP ne doivent jamais être réutilisés en production ni exposés sur Internet.
* **Volumes Docker :** Ne lancez jamais `docker compose down -v` sans sauvegarde préalable, sous peine d'effacer définitivement toutes vos bases de données.
* **Assistance technique :** En cas de blocage, signalez le problème en fournissant systématiquement la commande exécutée, le message d'erreur complet et la version de votre environnement (`docker --version`), sans divulguer de secrets.

---

## 10. Références Officielles

* [Documentation officielle MongoDB](https://www.mongodb.com/docs/)
* [Documentation du shell `mongosh](https://www.mongodb.com/docs/mongodb-shell/)`
* [Documentation PyMongo](https://pymongo.readthedocs.io/)
* [Documentation Docker Compose](https://docs.docker.com/compose/)