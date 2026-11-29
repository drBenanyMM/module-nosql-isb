# Cours Prérequis (Module 0) : Comprendre, Observer et Mesurer les Fondamentaux de MongoDB

**Module :** Bases de Données NoSQL — Master 1 Intelligence Artificielle  
**Enseignant :** Dr. Mohamed Mahmoud EL BENANY  
**Prérequis :** Environnement Docker opérationnel (`isb-mongodb`) et collection `restaurants` importée dans la base `ISB`.

---

## Pourquoi ce cours prérequis ?

Avant d'écrire des requêtes complexes (`find`, filtrages imbriqués, projections), il est indispensable de comprendre **ce qui se passe réellement sous le capot** entre votre terminal (`mongosh`, le client) et le serveur (`mongod`).  
Dans ce module pratique, nous allons **démystifier, exécuter et mesurer** quatre concepts fondamentaux :
1. **L'anatomie BSON** (types internes et poids réel en mémoire).
2. **La notion de Clause / Prédicat** (comment MongoDB évalue un document filtre).
3. **Le Curseur (`FindCursor`) et le Batching** (comment les données voyagent par lots sur le réseau sans saturer la RAM).
4. **La Mesure d'Exécution (`explain`)** (comment chronométrer une requête et compter les documents lus sur disque).

---

## 1. Anatomie d'un Document BSON et Types Internes

En SQL, une ligne appartient à une table au schéma fixe. En MongoDB, chaque document est un arbre **BSON** (*Binary JSON*) auto-descriptif : il transporte à la fois **le nom de ses clés**, **leurs types binaires** et **leurs valeurs**.

### Manipulation pratique dans `mongosh`

Ouvrez votre terminal et lancez `mongosh` sur la base `ISB` :
```bash
docker exec -it isb-mongodb mongosh -u admin -p adminpassword --authenticationDatabase admin
```

Exécutez les commandes suivantes pour inspecter physiquement un document :
```javascript
use ISB

// 1. Récupérer un seul document en mémoire (objet JavaScript pur, pas un curseur)
const doc = db.restaurants.findOne()
printjson(doc)

// 2. Mesurer la taille exacte en octets de ce document BSON
Object.bsonsize(doc)
db.restaurants.aggregate([
  { $match: { _id: doc._id } },
  { $project: { taille_octets: { $bsonSize: "$$ROOT" } } }
])

// 3. Vérifier le type interne d'un champ
typeof doc.name                 // "string"
typeof doc.address.coord        // "object" (Array)
doc.grades[0].date instanceof Date // true (Type BSON Date 64-bit)
```

> **À retenir :** `findOne()` retourne directement **un document** (un objet), tandis que `find()` retourne **un curseur** (un pointeur vers un flux de résultats).

---

## 2. Qu'est-ce qu'une « Clause » (Prédicat) en MongoDB ?

En SQL, on écrit des clauses textuelles (`WHERE borough = 'Bronx'`). En MongoDB, une clause est une **structure de données BSON** (un dictionnaire clé-valeur) qui agit comme un **patron de filtrage (*Query By Example*)**.

* **Clause simple :** `{ borough: "Bronx" }` $\rightarrow$ *« Le champ `borough` doit être égal à `"Bronx"` »*.
* **Clause avec opérateur :** `{ "grades.score": { $gt: 50 } }` $\rightarrow$ *« Au moins un élément de `grades` doit avoir un `score` $> 50$ »*.
* **Conjonction de clauses :** `{ borough: "Bronx", cuisine: "Bakery" }` $\rightarrow$ *« Les deux conditions doivent être vraies simultanément »*.

### Observation pratique
Puisqu'une clause est un simple objet JavaScript/BSON, vous pouvez la stocker dans une variable, la modifier et la réutiliser :
```javascript
const maClause = { borough: "Manhattan", cuisine: "French" }
const maProjection = { name: 1, "address.street": 1, _id: 0 }

db.restaurants.find(maClause, maProjection).limit(5)
```

---

## 3. Le Curseur (`FindCursor`) et le Mécanisme de Batching

### 3.1 Le problème de la mémoire et du réseau
La collection `restaurants` contient **25 359 documents**. Si `db.restaurants.find()` transférait instantanément les 25 359 documents d'un coup, le réseau et la mémoire vive (RAM) du client seraient saturés sur des collections de plusieurs millions de documents.

### 3.2 Comment fonctionne un Curseur + Batch ?
1. Lorsque vous appelez `const curseur = db.restaurants.find()`, **aucun document n'est encore affiché** : le serveur prépare l'exécution et renvoie uniquement le **premier lot (*First Batch*)** de **101 documents** (ou 1 Mo maximum) accompagné d'un identifiant de curseur (`cursorId`).
2. Dans `mongosh`, le shell consomme automatiquement les **20 premiers documents** du lot pour les afficher, puis attend que vous tapiez **`it`** (*iterate*) pour afficher les 20 suivants.
3. Une fois les 101 premiers documents consommés, le client envoie en arrière-plan une commande **`getMore`** au serveur pour récupérer le **lot suivant (*Next Batch*, jusqu'à 4 Mo ou `batchSize`)**, jusqu'à épuisement du curseur (`cursorId: 0`).

```
Client (mongosh)                                   Serveur (mongod)
      |                                                   |
      |--- 1. find({ borough: "Bronx" }) ---------------->|
      |<-- 2. Batch 1 (101 docs) + cursorId: 849201 ------|
      |                                                   |
      |  [Itération locale en RAM sur les 101 docs]       |
      |                                                   |
      |--- 3. getMore(cursorId: 849201, batchSize) ------>|
      |<-- 4. Batch 2 (N docs) + cursorId: 849201 --------|
      |                      ...                          |
      |<-- N. Dernier Batch + cursorId: 0 (Fermé) --------|
```

### 3.3 Exercices Pratiques : Manipuler et Observer un Curseur en Direct

Exécutez ce laboratoire pas à pas dans `mongosh` :

#### Manipulation 1 : Créer un curseur sans le consommer
```javascript
// Assigner find() à une variable empêche mongosh d'afficher les 20 premiers résultats
const c = db.restaurants.find({ borough: "Brooklyn" }, { name: 1, _id: 0 })

// Vérifier s'il reste des documents à lire
c.hasNext() // true

// Lire manuellement document par document (un par un)
c.next()    // Affiche le 1er restaurant
c.next()    // Affiche le 2e restaurant

// Combien de documents sont actuellement chargés en mémoire locale dans le batch ?
c.objsLeftInBatch() // Affiche 99 (101 du 1er batch moins les 2 lus avec next())
```


#### Manipulation 2 : Contrôler la taille des lots avec `.batchSize()`
```javascript
// Forcer le serveur à envoyer des paquets de 5 documents maximum par aller-retour réseau
const cPetitLot = db.restaurants.find({ borough: "Queens" }).batchSize(5)

cPetitLot.objsLeftInBatch() // Affiche 0 (le curseur est lazy : aucune requête n'a encore été envoyée)

// 1. Déclencher l'ouverture du curseur (charge le 1er lot de 5 documents et consomme le 1er)
cPetitLot.next().name       // Ex: "Carvel Ice Cream"
cPetitLot.objsLeftInBatch() // Affiche 4 (il reste 4 documents dans le 1er lot)

// 2. Consommer les 4 documents restants du 1er lot
for (let i = 0; i < 4; i++) {
  print(cPetitLot.next().name)
}

cPetitLot.objsLeftInBatch() // Affiche 0 (le 1er lot local est maintenant vide)

// 3. L'appel suivant déclenche automatiquement une requête réseau 'getMore' vers mongod
cPetitLot.next().name
cPetitLot.objsLeftInBatch() // Affiche 4 (un nouveau lot de 5 a été chargé et 1 document consommé !)
```

#### Manipulation 3 : Itération fonctionnelle et épuisement
```javascript
// 1. Convertir les 10 premiers résultats d'un curseur en tableau JavaScript en RAM
const cTop10 = db.restaurants.find({}, { name: 1, _id: 0 }).limit(10)
const top10 = cTop10.toArray()

top10.length         // Affiche 10
cTop10.hasNext()     // Affiche false (le curseur est épuisé)
cTop10.toArray()     // Retourne [] (un curseur épuisé ne peut pas être relu !)

// 2. Itération fonctionnelle avec .forEach() (épuise également le curseur)
db.restaurants
  .find({ borough: "Bronx" }, { name: 1, _id: 0 })
  .limit(3)
  .forEach(doc => print("Restaurant : " + doc.name))

// 3. Fermeture manuelle d'un curseur non épuisé
// Utile pour libérer immédiatement la mémoire et le cursorId sur le serveur
// si l'on décide d'arrêter la lecture avant la fin des résultats
cPetitLot.close()
cPetitLot.isClosed() // Affiche true
```

---

## 4. Mesurer et Diagnostiquer une Requête avec `.explain("executionStats")`

Un ingénieur Data/IA ne devine jamais si une requête est rapide : il la mesure. La méthode `.explain("executionStats")` demande à MongoDB d'exécuter la requête et de retourner ses métriques internes au lieu des documents.

### 4.1 Les 4 indicateurs vitaux à lire
1. **`stage` :**
   * `COLLSCAN` (*Collection Scan*) : MongoDB a dû lire **tous les documents** de la collection un par un (lent à grande échelle).
   * `IXSCAN` (*Index Scan*) : MongoDB a utilisé un index B-Tree (très rapide).
2. **`nReturned` :** Nombre de documents réellement renvoyés par la requête.
3. **`totalDocsExamined` :** Nombre de documents lus sur disque/RAM pour répondre.
   * *Ratio d'efficacité :* $\text{Ratio} = \frac{\text{totalDocsExamined}}{\text{nReturned}}$. L'idéal est un ratio proche de **$1$**.
4. **`executionTimeMillis` :** Temps total d'exécution côté serveur en millisecondes.

### 4.2 Exercice de Mesure en Direct dans le Terminal

Exécutez ces deux mesures et comparez les résultats :

```javascript
// 0. (Optionnel) S'assurer qu'aucun index n'existe sur restaurant_id avant de commencer
db.restaurants.dropIndex({ restaurant_id: 1 }) // Ignorer l'erreur si l'index n'existe pas encore

// 1. Mesure AVANT indexation (observez COLLSCAN et totalDocsExamined)
const statsAvant = db.restaurants.find({ restaurant_id: "40356018" }).explain("executionStats")
printjson({
  etape: statsAvant.queryPlanner.winningPlan.stage,
  cles_index_examinees: statsAvant.executionStats.totalKeysExamined,
  documents_examines: statsAvant.executionStats.totalDocsExamined,
  documents_renvoyes: statsAvant.executionStats.nReturned,
  temps_ms: statsAvant.executionStats.executionTimeMillis
})
// Résultat attendu : COLLSCAN, 0 clé examinée, 25 359 documents examinés pour 1 seul renvoyé !

// 2. Création d'un index ascendant sur le champ restaurant_id
db.restaurants.createIndex({ restaurant_id: 1 })

// 3. Mesure APRÈS indexation (observez IXSCAN et totalDocsExamined)
const statsApres = db.restaurants.find({ restaurant_id: "40356018" }).explain("executionStats")
printjson({
  etape_principale: statsApres.queryPlanner.winningPlan.stage,             // FETCH (récupération du document)
  etape_index: statsApres.queryPlanner.winningPlan.inputStage.stage,       // IXSCAN (parcours de l'index)
  cles_index_examinees: statsApres.executionStats.totalKeysExamined,       // 1 seule entrée d'index lue
  documents_examines: statsApres.executionStats.totalDocsExamined,         // 1 seul document lu sur disque
  documents_renvoyes: statsApres.executionStats.nReturned,                 // 1 document renvoyé
  temps_ms: statsApres.executionStats.executionTimeMillis                  // 0 ms
})
```

---

## 5. Atelier Pratique de Validation (À faire avant le TP0/TP1)

Exécutez ces 5 défis dans `mongosh` et notez les valeurs observées :

1. **Poids BSON :** Calculez avec `Object.bsonsize()` la taille en octets du premier restaurant de `"Manhattan"` (`db.restaurants.findOne({ borough: "Manhattan" })`). Comparez-la à la taille du même document projeté sur `{ name: 1, _id: 0 }`. Que concluez-vous sur l'intérêt réseau des projections ?
2. **Curseur & `objsLeftInBatch()` :** Ouvrez un curseur sur tous les restaurants de `"Staten Island"` sans `.batchSize()`. Combien y en a-t-il au total (`countDocuments`) ? Combien sont chargés dans le premier lot (`objsLeftInBatch()`) ? Pourquoi ce chiffre est-il inférieur à 101 ?
3. **Pagination vs Curseur :** Comparez le nombre de documents examinés (`totalDocsExamined`) entre :
   * `db.restaurants.find().skip(20000).limit(5).explain("executionStats")`
   * Expliquez pourquoi `.skip(20000)` oblige quand même MongoDB à examiner `20 005` documents.
4. **Mesure d'un filtrage sur tableau :** Lancez `.explain("executionStats")` sur `{ "grades.score": { $gt: 80 } }`. Combien de documents sont examinés et combien sont retournés ?
5. **Nettoyage :** Supprimez l'index de test créé plus haut avec `db.restaurants.dropIndex({ restaurant_id: 1 })` pour repartir sur une base vierge avant le TP.

---

## 6. Ressources Vidéo Recommandées (YouTube)

Pour visualiser ces mécanismes en complément de vos manipulations dans le terminal :

* **Fonctionnement détaillé des Curseurs et du Batching :**  
  [Why MongoDB is So Fast: Understanding Cursors and Batching in MongoDB](https://www.youtube.com/watch?v=in4rMwVkUwQ) *(procademy — 13 min : explication visuelle du premier batch de 101 documents, de `getMore` et de la gestion mémoire).*
* **Itération d'un Curseur dans `mongosh` :**  
  [MongoDB CRUD Operations: Iterate Cursor in MongoDB Shell](https://www.youtube.com/watch?v=KZZRXslCTL4) *(Bogdan Stashchuk — 2 min : démonstration rapide de l'itération manuelle dans le shell).*
* **Curseur vs Pagination (`skip`/`limit`) sur 1 million de documents :**  
  [MongoDB Cursor vs Pagination | Process 1 Million Records in seconds](https://www.youtube.com/watch?v=mrMZd1h-fU8) *(ConquerTheFear — 13 min : benchmark concret montrant pourquoi un curseur en streaming surpasse largement `skip`/`limit` sur de gros volumes).*
```