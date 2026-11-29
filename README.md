# Bases de données NoSQL — ISB

**Master 1 Intelligence Artificielle · Année universitaire 2026–2027**  
**Enseignant : Dr. Mohamed Mahmoud EL BENANY**

[![GitHub](https://img.shields.io/badge/GitHub-module--nosql--isb-181717?logo=github)](https://github.com/drBenanyMM/module-nosql-isb)

## 1. Présentation

Ce dépôt constitue l'espace pédagogique du module. Il rassemble les cours, guides, données, travaux pratiques et corrections publiées progressivement pendant les 12 semaines. Consultez-le avant chaque séance.

### Objectifs

- Comprendre les limites du relationnel et les familles NoSQL.
- Distinguer serveur, client, base, collection, document, JSON et BSON.
- Interroger MongoDB, filtrer, projeter, agréger et analyser les données.
- Comprendre les index, la réplication, le partitionnement et la cohérence.
- Découvrir Redis, Cassandra, Neo4j et les bases vectorielles.
- Reproduire les expériences et justifier les résultats obtenus.

## 2. Démarrage rapide

Prérequis : notions de bases de données, SQL, terminal et programmation. Installer Git, VS Code et un environnement MongoDB selon les guides suivants.

- [Guide d'installation PDF (macOS, Linux, WSL, Windows)](00-environnement/guide_installation_mongodb.pdf)
- [Installation et configuration](00-environnement/INSTALL.md)
- [Configuration Docker Compose](00-environnement/docker-compose.yml)

Deux approches sont possibles : installation native ou Docker. Ne démarrez pas deux serveurs sur le même port. Docker Desktop ou un moteur compatible avec Compose est nécessaire pour la seconde approche.

### Télécharger le dépôt (une seule fois)

```bash
git clone https://github.com/drBenanyMM/module-nosql-isb.git
cd module-nosql-isb
code .
```

Si `code` n'est pas disponible, ouvrir le dossier depuis VS Code.

### Démarrer l'environnement Docker

Depuis la racine du dépôt :

```bash
docker compose -f 00-environnement/docker-compose.yml up -d
docker compose -f 00-environnement/docker-compose.yml ps
```

Suivre ensuite les instructions d'importation du guide INSTALL. Examiner les scripts avant exécution : une réimportation peut modifier les données selon les options utilisées.

```bash
docker exec -it isb-mongodb mongosh -u admin --authenticationDatabase admin -p
```

Saisir le mot de passe pédagogique configuré localement. Dans `mongosh` :

```javascript
show dbs
```

Sélectionner la base et les collections avec leur casse exacte, conformément au guide d'importation. Vérifier leur contenu avant de commencer le TP.

## 3. Ressources disponibles

| Ressource | Accès |
|---|---|
| CM01 — Du relationnel au NoSQL | [PDF](cm/CM01_Du_relationnel_au_NoSQL.pdf) |
| Supports de cours | [Dossier CM](cm/) |
| TP0 — Prise en main | [Énoncé](tp/TP0_Prise_en_main_ISB/README.md) |
| Fondamentaux, curseurs et batches | [Mini-cours](tp/TP0_Prise_en_main_ISB/00_PREREQUIS_FONDAMENTAUX_CURSEURS_BATCH.md) |
| Find, filtres et projections | [Mini-cours](tp/TP0_Prise_en_main_ISB/01_MINICOURS_FIND_FILTRES_PROJECTIONS.md) |
| Infographie MongoDB | [Image](tp/TP0_Prise_en_main_ISB/Infographie_MongoDB.png) |
| TP1 — Find, filtrage et projection | [Travail à faire](tp/TP01_Find_Filtres_Projections/TP1_A_FAIRE.md) |
| Données ISB | [JSON](data/isb/) |
| Restaurants | [Dataset JSON](data/restaurants.json) |

## 4. Progression prévisionnelle

Le calendrier ci-dessous est indicatif et sera ajusté à la progression effective du cours. La disponibilité d'une ressource ne signifie pas que la séance correspondante a déjà eu lieu.

| Semaine | Thème | Ressources / activités |
|---|---|---|
| S01 | Architecture NoSQL et prise en main | [CM01](cm/CM01_Du_relationnel_au_NoSQL.pdf), [TP0](tp/TP0_Prise_en_main_ISB/) |
| S02 | Lecture, filtrage, projection | [TP1](tp/TP01_Find_Filtres_Projections/TP1_A_FAIRE.md) |
| S03 | Agrégation et statistiques | À venir |
| S04 | Systèmes distribués et cohérence | À venir |
| S05 | Stockage et indexation | À venir |
| S06 | Redis | À venir |
| S07 | MongoDB : performance et transactions | À venir |
| S08 | Réplication et sharding | À venir |
| S09 | Cassandra | À venir |
| S10 | Neo4j et graphes | À venir |
| S11 | Bases vectorielles et RAG | À venir |
| S12 | Projet intégrateur et synthèse | À venir |

## 5. Jeux de données

| Dataset | Contenu | Objectif |
|---|---|---|
| ISB | Étudiants, professeurs, modules | Modélisation et premières requêtes |
| Restaurants | Restaurants et inspections | Filtres, tableaux, agrégations |
| Autres datasets | Selon les prochains TP | Analyse et systèmes spécialisés |

Source du dataset restaurants : [F.-X. Jollois](https://fxjollois.github.io/donnees/restaurants.json). L'effectif attendu est de 25 359 documents ; vérifier après importation. Ne jamais utiliser de données personnelles réelles dans les exercices publics.

## 6. Clients et serveurs

| Type de client | Exemple |
|---|---|
| CLI | mongosh |
| GUI | MongoDB Compass |
| Web | mongo-express, si configuré |
| API | Service HTTP intermédiaire |
| Programme | Python/PyMongo, Java ou JavaScript avec pilote MongoDB |

Le serveur `mongod` gère les données. Les clients communiquent avec lui directement via le protocole MongoDB ou indirectement via une application/API. Pour les TP concernés, utiliser au moins deux clients et comparer les résultats.

## 7. Travail hebdomadaire avec Git

Avant chaque séance, depuis la racine du dépôt :

```bash
git status
git pull --ff-only origin main
```

Créer un espace personnel :

```bash
mkdir -p mes_reponses
```

Conserver les réponses dans ce dossier ignoré par Git. Ne pas modifier les supports officiels pour éviter les conflits. Attention : un dossier ignoré n'est ni sauvegardé ni transmis par Git ; conserver une copie de vos travaux.

## 8. Méthode de travail et rendu

Pour chaque exercice : comprendre la question, prédire le résultat, écrire la requête, l'exécuter, observer puis justifier le résultat.

Préparer un fichier `.js` exécutable dans mongosh, accompagné des résultats et explications demandés. Les commandes interactives `use` et `show` ne sont pas du JavaScript standard : dans un script, employer `db.getSiblingDB()` et `db.getCollectionNames()`.

Les dates limites, barèmes et modalités de dépôt seront annoncés par l'enseignant. En attendant, conserver les réponses localement. Ne pas publier les devoirs dans le dépôt officiel. Les corrections des devoirs évalués seront diffusées après la clôture des rendus.

## 9. Sécurité et bonnes pratiques

- Les identifiants pédagogiques publics ne doivent jamais être réutilisés en production.
- Limiter les ports des services locaux à l'interface loopback lorsque possible ; ne pas exposer MongoDB ou mongo-express sur Internet.
- Ne jamais publier de secrets, de fichiers `.env` ou de données personnelles.
- Ne pas supprimer les volumes Docker sans sauvegarde : `docker compose down -v` peut effacer les données.
- Signaler les erreurs avec la commande utilisée, le résultat et la version du logiciel, sans communiquer de secrets.

## 10. Références et assistance

- [Documentation MongoDB](https://www.mongodb.com/docs/)
- [Documentation mongosh](https://www.mongodb.com/docs/mongodb-shell/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Git](https://git-scm.com/doc)

Pour les questions pédagogiques, utiliser le canal de communication annoncé en cours. Pour les anomalies techniques, fournir une description reproductible.

---

**Dépôt évolutif — 2026–2027.** Les ressources seront complétées au fil des séances.
