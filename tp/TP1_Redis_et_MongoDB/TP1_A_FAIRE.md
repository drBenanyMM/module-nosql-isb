# TP0 — Prise en main de MongoDB : création, filtrage et projection

**Module :** Bases de données NoSQL — Master 1 Intelligence Artificielle — 2026–2027  
**Enseignant :** Dr. Mohamed Mahmoud EL BENANY  
**Durée indicative :** 3 heures (dont 90 minutes pour les 20 questions)  
**Version :** étudiant 

## 1. Objectifs pédagogiques

- Distinguer serveur `mongod`, client CLI `mongosh`, client GUI Compass et éditeur VS Code.
- Créer une base, des collections et des documents BSON avec `insertOne()` et `insertMany()`.
- Maîtriser `findOne()`, `find(filtre, projection)`, les opérateurs de comparaison, de logique et de tableaux.
- Distinguer champ absent, valeur nulle et type BSON ; vérifier les résultats avec deux clients.

## 2. Environnement et connexion

Consulter `00-environnement/INSTALL.md` si ce fichier est disponible dans votre projet.

Dans le terminal système :

```bash
docker ps
docker exec -it isb-mongodb mongosh -u admin --authenticationDatabase admin -p
```

Saisir le mot de passe configuré dans votre environnement à l'invite. Ne pas le placer dans le script rendu.

Dans `mongosh` :

```javascript
db.version()
db.runCommand({ping: 1})
show dbs
use ISB
show collections
db.restaurants.countDocuments({})
```

Effectif attendu pour le fichier historique : 25 359 restaurants. En cas d'écart, vérifier l'importation avant de poursuivre. La version du serveur et celle du client sont distinctes (`mongosh --version` dans le terminal).

Si le dataset manque, télécharger [restaurants.json](https://fxjollois.github.io/donnees/restaurants.json), inspecter son format et l'importer avec Compass ou `mongoimport` (option `--jsonArray` uniquement pour un tableau JSON). Ne pas réimporter une collection déjà complète.

## 3. Organisation du travail

```text
TP0_Prise_en_main_ISB/
  mes_reponses/
    tp0_initialisation.js
    tp0_requetes.js
    observations.md
```

Créer le dossier `mes_reponses` et les trois fichiers dans VS Code. Inscrire nom, prénom et groupe en en-tête. Dans un fichier JavaScript exécuté par `mongosh`, utiliser `db.getSiblingDB("ISB")` plutôt que la commande interactive `use ISB` ; utiliser `printjson()` pour afficher les résultats et `.limit(10).toArray()` pour les aperçus volumineux.

## 4. Partie A — Création de la base pédagogique (préparation)

Dans une instance individuelle, sélectionner `ISB`. Si les collections existent déjà, ne pas les écraser : vérifier leur contenu et demander à l'enseignant une base individuelle si nécessaire. Les données suivantes sont fictives, sauf le nom de l'enseignant indiqué dans l'énoncé. Les codes de modules sont pédagogiques.

1. Sélectionner la base `ISB`.
2. Insérer cinq étudiants avec `insertMany()`.
3. Insérer un professeur avec `insertOne()`.
4. Insérer deux modules NoSQL et Python avec `insertMany()`.
5. Lister les collections.
6. Consulter les trois collections.
7. Vérifier les effectifs 5, 1 et 2.
8. Afficher uniquement les noms et prénoms des étudiants, sans `_id`.

### Données de référence pour les insertions

```javascript
const etudiants = [
  {_id:"ISB2026001", matricule:"ISB2026001", nom:"OULD Ahmed", prenom:"Mohamed", filiere:"IA", niveau:"M1", age:23, moyenne:16},
  {_id:"ISB2026002", matricule:"ISB2026002", nom:"MINT Salem", prenom:"Mariem", filiere:"IA", niveau:"M1", age:22, moyenne:12},
  {_id:"ISB2026003", matricule:"ISB2026003", nom:"Diallo", prenom:"Ali", filiere:"Data Science", niveau:"M1", age:25, moyenne:14},
  {_id:"ISB2026004", matricule:"ISB2026004", nom:"MINT Ali", prenom:"Aicha", filiere:"IA", niveau:"M1", age:24, moyenne:17},
  {_id:"ISB2026005", matricule:"ISB2026005", nom:"OULD Sidi", prenom:"Salem", filiere:"Data Science", niveau:"M1", age:21, moyenne:9}
];
const professeur = {_id:"P001", nom:"EL BENANY", prenom:"Mohamed Mahmoud", specialite:"Informatique"};
const modules = [
  {_id:"MOD-NOSQL", code:"MOD-NOSQL", intitule:"NoSQL", enseignant:"P001"},
  {_id:"MOD-PYTHON", code:"MOD-PYTHON", intitule:"Python", enseignant:"P001"}
];
```

Compléter les commandes d'insertion vous-même. Exécuter une seule fois dans des collections vides. Une base MongoDB est matérialisée lors de la création effective d'une collection ou d'une écriture. Les références `enseignant` ne sont pas des clés étrangères automatiquement contrôlées.

## 5. Partie B — Préparation du deuxième dataset de lecture

Le TP de 20 questions utilise `ISB.restaurants` et `ISB_LAB_LECTURE.Etudiants_TP`. Cette dernière collection est volontairement distincte de `ISB.Etudiants` : elle utilise `note` (et non `moyenne`), des tableaux `modules` et des cas de valeurs nulles ou absentes.

Exécuter une seule fois dans une collection neuve, dans le shell interactif :

```javascript
use ISB_LAB_LECTURE
db.Etudiants_TP.insertMany([
  {_id: "E1", nom: "Ahmed", age: 23, filiere: "IA", note: 16, modules: ["NoSQL", "ML"], actif: true},
  {_id: "E2", nom: "Mariem", age: 22, filiere: "IA", note: 12, modules: ["NoSQL"], actif: true},
  {_id: "E3", nom: "Salem", age: 25, filiere: "Cyber", note: 14, modules: ["NoSQL", "Reseaux"], actif: false},
  {_id: "E4", nom: "Aicha", age: 24, filiere: "IA", note: null, modules: [], actif: true},
  {_id: "E5", nom: "Ali", age: 21, filiere: "Cyber", modules: ["ML"], actif: true}
])
```

Vérifier que `db.Etudiants_TP.countDocuments({})` retourne 5. Ne pas modifier ces documents pendant les questions.

## 6. Partie C — Les 20 questions de lecture (notées)

Pour la série A, exécuter `use ISB`. Pour la série B, exécuter `use ISB_LAB_LECTURE`. Dans le fichier de rendu, sélectionner explicitement la base avec `db.getSiblingDB()`.

## Série A — Restaurants (10 questions)

1. Afficher un seul restaurant avec `findOne()`.
2. Afficher uniquement `name`, `borough` et `cuisine`, sans `_id`, pour tous les restaurants.
3. Afficher les restaurants du Bronx en masquant uniquement `grades` et `_id`.
4. Afficher les noms et rues des restaurants de Manhattan proposant une cuisine française (`French`).
5. Afficher les noms et quartiers des restaurants de Queens ou Brooklyn proposant une cuisine `Italian` ou `Pizza` (`$in`).
6. Afficher les noms et cuisines des restaurants dont le quartier existe, n'est pas nul et n'est pas `Missing`, et dont la cuisine est `Japanese` ou `Chinese` (utiliser `$or`).
7. Afficher les noms et codes postaux des restaurants situés sur `Broadway` dans le code postal `10019` (notation pointée).
8. Afficher les noms des restaurants dont le nom commence par `Wil` ou se termine par `Pizza`, sans distinction de casse (`$regex`).
9. Afficher les noms des restaurants ayant au moins une inspection avec un score strictement supérieur à 80 (`grades.score`).
10. Afficher les noms des restaurants ayant obtenu, lors d'une même inspection, la note `A` et un score inférieur ou égal à 3 (`$elemMatch`). Ne retourner que le premier élément de `grades` satisfaisant ces deux conditions, à l'aide d'une projection `$elemMatch`.

## Série B — Étudiants (10 questions)

11. Afficher uniquement les noms et filières des étudiants, sans `_id`.
12. Afficher tous les champs des étudiants actifs sauf `modules` et `_id`.
13. Afficher les noms et âges des étudiants âgés de 22 à 24 ans inclus (`$gte`, `$lte`).
14. Afficher les noms et notes des étudiants de la filière IA ayant une note supérieure ou égale à 14.
15. Afficher les noms des étudiants dont la filière n'est pas IA ou dont l'âge est inférieur à 22 ans (`$or`, `$ne`, `$lt`).
16. Afficher les noms des étudiants suivant simultanément les modules NoSQL et ML (`$all`).
17. Afficher les noms des étudiants suivant exactement un module (`$size`).
18. Afficher les noms et le premier module de chaque étudiant (`$slice` en projection).
19. Afficher les noms des étudiants dont le champ `note` est absent (`$exists`), puis ceux dont la note est explicitement nulle (combiner égalité à `null` et existence du champ).
20. Afficher les noms et notes des étudiants dont la note est numérique (`$type: "number"`) et qui sont actifs.

## 7. Rappels syntaxiques

| Notion | Syntaxe générique |
|---|---|
| Lecture | `db.collection.find(filtre, projection)` |
| Égalité | `{champ: valeur}` ou `{champ: {$eq: valeur}}` |
| Comparaison | `$ne`, `$gt`, `$gte`, `$lt`, `$lte` |
| Logique | `{$or: [condition1, condition2]}` ; ET implicite entre champs distincts |
| Appartenance | `$in`, `$nin`, `$all` |
| Champ imbriqué | `{"objet.champ": valeur}` |
| Projection | `{champ: 1, _id: 0}` ou `{champ: 0}` |
| Tableau | `$elemMatch`, `$size`, `$slice` (projection) |
| Structure | `$exists`, `$type` |
| Regex | `{champ: {$regex: "^mot", $options: "i"}}` |
| Comptage de préparation | `db.collection.countDocuments({})` |

Ne pas mélanger inclusion et exclusion ordinaires, sauf `_id`. Un filtre `{champ: null}` sélectionne aussi les champs absents. `$elemMatch` en filtrage sélectionne un document ; en projection il retourne le premier élément correspondant. `find()` retourne un curseur, pas un tableau. Le tri et la pagination seront approfondis dans le TP suivant.

## 8. Vérification avec deux clients

Dans Compass, se connecter au même serveur via son port publié (vérifier `docker port isb-mongodb`), avec les mêmes paramètres d'authentification. Vérifier les effectifs et reproduire au moins deux requêtes du TP en renseignant Filter et Project. VS Code est ici un éditeur ; son terminal permet de lancer le client CLI.

## 9. Rendu et évaluation

Pour chacune des 20 questions, fournir la commande, une explication du filtre et de la projection, et un extrait du résultat. Pour la série B, prédire les identifiants avant exécution. Joindre les preuves de vérification avec Compass.

Barème : 1 point par question (0,5 syntaxe ; 0,25 sémantique ; 0,25 résultat et justification), soit 20 points. La préparation est un prérequis non noté. Aucune agrégation, mise à jour ou suppression pendant la partie C.

## 10. Références et limites

- [MongoDB 7.0 — Query Documents](https://www.mongodb.com/docs/v7.0/tutorial/query-documents/)
- [MongoDB 7.0 — Projection](https://www.mongodb.com/docs/v7.0/tutorial/project-fields-from-query-results/)
- [F.-X. Jollois — restaurants.json](https://fxjollois.github.io/donnees/restaurants.json)

