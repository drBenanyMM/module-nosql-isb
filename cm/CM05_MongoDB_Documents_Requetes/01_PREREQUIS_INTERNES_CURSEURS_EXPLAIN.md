# Module 01 : Prérequis Internes — Anatomie BSON, Curseurs, Batching & Diagnostic `explain()`

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Prérequis techniques :** Module 00 validé (`isb-mongodb` actif, collections `restaurants` et `movies` importées dans la base `isb`).  
**Références au support officiel (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 3 — Stockage et indexation : Les B-arbres* (Section 3.2, p. 13)
* *Chapitre 5 — Bases orientées documents : Le modèle document* (Section 5.1, p. 21)
* *Chapitre 5 — Index et plans d'exécution* (Section 5.3, p. 22)
* *Travaux Dirigés 3 — Exercice TD 3.3 : Index et lecture de plan* (p. 50)
* *Travaux Pratiques 2.2 — Index et plans d'exécution* (p. 63)
* *Annexe A.2 — Aide-mémoire comparatif* (p. 72)

---

## 1. Objectifs Pédagogiques de ce Module

Avant d'écrire des requêtes complexes (`find()`, filtrages imbriqués, projections et agrégations), un ingénieur Data / IA doit comprendre **comment le moteur MongoDB (`mongod`) stocke, transfère et recherche physiquement les données**.  
En lien direct avec les objectifs d'apprentissage **n° 03** (*structures de stockage B-arbres*) et **n° 06** (*langage de requête MongoDB*) du syllabus (p. iii), ce module pratique vous permet de :
1. **Inspecter l'anatomie d'un document BSON** et mesurer son poids réel en octets (Chapitre 5.1, p. 21).
2. **Comprendre la notion de Clause / Prédicat** (*Query By Example*).
3. **Observer et piloter un Curseur (`FindCursor`)** et son mécanisme de transfert par lots (*Batching*) en mémoire vive.
4. **Mesurer et diagnostiquer les performances d'une requête** grâce à `.explain("executionStats")` en distinguant un balayage séquentiel (`COLLSCAN`) d'un parcours d'index B-arbre (`IXSCAN`) (Chapitre 5.3, p. 22 & TD 3.3, p. 50).

---

## 2. Anatomie d'un Document BSON et Types Internes

Comme présenté au **Chapitre 5 (Section 5.1, p. 21)** du support de cours, MongoDB ne stocke pas du texte JSON brut, mais du **BSON** (*Binary JSON*) :
* Un document est auto-descriptif : il embarque les **noms des clés**, les **types binaires précis** (chaînes UTF-8, entiers 32/64 bits, flottants, dates `ISODate`, tableaux, sous-documents, `ObjectId` de 12 octets) et les **valeurs**.
* La taille maximale d'un document BSON est strictement limitée à **16 Mo** (propriété fondamentale qui justifie les choix de modélisation entre imbrication et référence étudiés au Chapitre 5.5, p. 24, et au TD 3.1, p. 49).

### 2.1 Manipulation pratique dans `mongosh`

Connectez-vous à votre conteneur `isb-mongodb` (cf. Module 00 & Annexe A.1, p. 71) :
```bash
docker exec -it isb-mongodb mongosh -u <USERNAME> -p <PASSWORD> --authenticationDatabase admin

```

Basculez sur la base `isb` et inspectez physiquement la structure et le poids d'un document :

```javascript
use isb

// 1. Extraire un document unique en mémoire (retourne un objet JavaScript pur, et non un curseur)
const doc = db.restaurants.findOne()
printjson(doc)

// 2. Mesurer la taille binaire exacte (en octets) du document BSON complet
Object.bsonsize(doc)

// Alternative via l'opérateur d'agrégation $bsonSize (cf. Chapitre 5.4, p. 23)
db.restaurants.aggregate([
  { $match: { _id: doc._id } },
  { $project: { nom: "$name", taille_octets: { $bsonSize: "$$ROOT" } } }
])

// 3. Vérifier les types BSON internes des champs
typeof doc.name                  // "string"
Array.isArray(doc.address.coord) // true (Tableau de coordonnées [longitude, latitude])
doc.grades[0].date instanceof Date // true (Type BSON Date 64-bit)

```

> **Distinction fondamentale :** `findOne()` exécute la requête et retourne immédiatement **un seul document** (un objet), tandis que `find()` retourne **un curseur** (`FindCursor`) prêt à itérer sur un flux de documents.

---

## 3. Qu'est-ce qu'une « Clause » (Prédicat) en MongoDB ?

En SQL, les conditions de filtrage sont exprimées sous forme de phrases déclaratives (`WHERE borough = 'Bronx'`). En MongoDB (Chapitre 5.2, p. 22), les requêtes sont **elles-mêmes des documents BSON** qui agissent comme un **patron de filtrage (*Query By Example*)** :

* **Clause d'égalité simple :** `{ borough: "Bronx" }` $\rightarrow$ *« Sélectionner les documents dont le champ `borough` vaut `"Bronx"` »*.
* **Clause avec opérateur :** `{ "grades.score": { $gt: 50 } }` $\rightarrow$ *« Sélectionner les documents dont au moins un élément du tableau `grades` possède un `score` $> 50$ »*.
* **Conjonction implicite (`ET`) :** `{ borough: "Bronx", cuisine: "Bakery" }` $\rightarrow$ *« Les deux conditions doivent être satisfaites simultanément »*.

### Manipulation pratique : Modularité des requêtes

Puisqu'un filtre et une projection sont de simples objets BSON/JavaScript, vous pouvez les stocker dans des variables, les composer et les réutiliser :

```javascript
const filtreManhattan = { borough: "Manhattan", cuisine: "French" }
const projectionLegere = { name: 1, "address.street": 1, _id: 0 }

db.restaurants.find(filtreManhattan, projectionLegere).limit(5)

```

---

## 4. Le Curseur (`FindCursor`) et le Mécanisme de Batching

### 4.1 Problématique réseau et mémoire

La collection `restaurants` contient **25 359 documents** (et `movies` plus de **36 000 documents**). En production, une collection peut atteindre des centaines de millions de documents. Si `db.restaurants.find()` transférait l'intégralité des résultats en une seule fois, la bande passante réseau et la mémoire vive (RAM) du client seraient immédiatement saturées.

### 4.2 Protocole de transfert par lots (*Batching*)

MongoDB résout ce problème grâce à l'évaluation paresseuse (*Lazy Evaluation*) d'un **curseur** :

1. **Initialisation (`find`) :** Lorsque vous appelez `const c = db.restaurants.find()`, aucune donnée n'est encore rapatriée tant que vous ne commencez pas à lire. Dès la première lecture, le serveur `mongod` exécute la requête et renvoie uniquement un **premier lot (*First Batch*)** de **101 documents** (ou 1 Mo maximum) accompagné d'un identifiant de session (`cursorId`).
2. **Affichage interactif dans `mongosh` :** Le shell consomme automatiquement les **20 premiers documents** du lot pour les afficher à l'écran, puis affiche `Type "it" for more` (la commande `it` — *iterate* — demande au curseur d'afficher les 20 suivants déjà présents en mémoire locale).
3. **Lots suivants (`getMore`) :** Une fois les 101 documents du premier lot épuisés, le client envoie automatiquement en arrière-plan une commande réseau **`getMore`** au serveur pour obtenir le **lot suivant (*Next Batch*, jusqu'à 4 Mo ou `batchSize`)**, jusqu'à fermeture du curseur (`cursorId: 0`).

```text
Client (mongosh / Python)                          Serveur (mongod)
        |                                                   |
        |--- 1. find({ borough: "Bronx" }) ---------------->|
        |<-- 2. First Batch (101 docs) + cursorId: 849201 --|
        |                                                   |
        |  [Consommation locale en RAM sur les 101 docs]    |
        |                                                   |
        |--- 3. getMore(cursorId: 849201, batchSize) ------>|
        |<-- 4. Next Batch (N docs) + cursorId: 849201 -----|
        |                       ...                         |
        |<-- N. Dernier Batch + cursorId: 0 (Fermé) --------|

```

### 4.3 Laboratoire Pratique : Piloter un Curseur en Direct

Exécutez ces trois manipulations séquentiellement dans `mongosh` :

#### Manipulation 1 : Inspecter le tampon mémoire (`objsLeftInBatch`)

```javascript
// Assigner find() à une variable empêche mongosh d'afficher automatiquement les 20 premiers résultats
const c = db.restaurants.find({ borough: "Brooklyn" }, { name: 1, _id: 0 })

// Vérifier s'il reste des documents à parcourir
c.hasNext() // true

// Lire manuellement document par document
c.next()    // Déclenche l'ouverture du curseur (charge 101 docs) et retourne le 1er
c.next()    // Retourne le 2e document depuis la RAM locale (sans requête réseau)

// Combien de documents restent-ils en mémoire dans le lot courant ?
c.objsLeftInBatch() // Affiche 99 (101 du 1er lot - 2 déjà lus via next())

```

#### Manipulation 2 : Forcer la taille des paquets réseau avec `.batchSize()`

```javascript
// Imposer des lots de 5 documents maximum par aller-retour réseau
const cPetitLot = db.restaurants.find({ borough: "Queens" }).batchSize(5)

cPetitLot.objsLeftInBatch() // 0 : le curseur est paresseux (aucun échange réseau effectué)

// 1. Première lecture : charge un lot de 5 documents et consomme le 1er
cPetitLot.next().name
cPetitLot.objsLeftInBatch() // Affiche 4

// 2. Vider les 4 documents restants du lot local
for (let i = 0; i < 4; i++) {
  print(cPetitLot.next().name)
}
cPetitLot.objsLeftInBatch() // Affiche 0 (le tampon local est vide)

// 3. L'appel suivant déclenche automatiquement un ordre réseau 'getMore' vers mongod
cPetitLot.next().name
cPetitLot.objsLeftInBatch() // Affiche 4 (un nouveau lot de 5 a été chargé et 1 lu)

```

#### Manipulation 3 : Conversion en tableau, épuisement et fermeture

```javascript
// 1. Charger les 10 premiers résultats dans un tableau JavaScript en RAM
const cTop10 = db.restaurants.find({}, { name: 1, _id: 0 }).limit(10)
const top10 = cTop10.toArray()

top10.length         // 10
cTop10.hasNext()     // false (le curseur est totalement épuisé)
cTop10.toArray()     // [] (un curseur épuisé ne peut pas être rembobiné)

// 2. Parcours fonctionnel avec .forEach()
db.restaurants
  .find({ borough: "Bronx" }, { name: 1, _id: 0 })
  .limit(3)
  .forEach(doc => print("Restaurant : " + doc.name))

// 3. Libérer explicitement un curseur non épuisé côté serveur
cPetitLot.close()
cPetitLot.isClosed() // true

```

---

## 5. Mesurer et Diagnostiquer une Requête avec `.explain("executionStats")`

Comme indiqué au **Chapitre 3 (Section 3.2, p. 13)** et au **Chapitre 5 (Section 5.3, p. 22)**, le moteur de stockage WiredTiger de MongoDB utilise des **B-arbres** (*B-trees*) pour ses index, permettant une recherche en temps logarithmique $O(\log n)$. Sans index adapté, MongoDB doit lire séquentiellement chaque document de la collection.

La méthode `.explain("executionStats")` (voir aussi **TD 3.3, p. 50** et **Annexe A.2, p. 72**) exécute la requête et retourne les statistiques réelles du moteur :

### 5.1 Les 4 métriques essentielles du plan d'exécution

1. **`winningPlan.stage` :**
* **`COLLSCAN`** (*Collection Scan*) : Balayage complet de la collection document par document (coûteux).
* **`IXSCAN`** (*Index Scan*) : Parcours rapide d'un index B-arbre, suivi généralement d'un **`FETCH`** pour récupérer le document complet sur disque/RAM.


2. **`totalKeysExamined` :** Nombre d'entrées d'index parcourues.
3. **`totalDocsExamined` :** Nombre de documents BSON lus pour filtrer les résultats.
* *Règle d'or (Chapitre 5.3, p. 22) :* Un plan optimal présente un ratio $\frac{\text{totalDocsExamined}}{\text{nReturned}}$ proche de **$1$**.


4. **`executionTimeMillis` :** Temps d'exécution côté serveur en millisecondes.

### 5.2 Expérimentation comparative : Avant et Après Indexation

Exécutez ce protocole de mesure dans `mongosh` sur le champ `restaurant_id` :

```javascript
// 1. Mesure SANS index (attendu : COLLSCAN sur les 25 359 documents)
const statsAvant = db.restaurants.find({ restaurant_id: "40356018" }).explain("executionStats")
printjson({
  etape: statsAvant.queryPlanner.winningPlan.stage,
  cles_index_examinees: statsAvant.executionStats.totalKeysExamined,
  documents_examines: statsAvant.executionStats.totalDocsExamined,
  documents_renvoyes: statsAvant.executionStats.nReturned,
  temps_ms: statsAvant.executionStats.executionTimeMillis
})

// 2. Création d'un index B-arbre ascendant sur restaurant_id (cf. Annexe A.2, p. 72)
db.restaurants.createIndex({ restaurant_id: 1 })

// 3. Mesure AVEC index (attendu : IXSCAN + FETCH, 1 seul document examiné)
const statsApres = db.restaurants.find({ restaurant_id: "40356018" }).explain("executionStats")
printjson({
  etape_principale: statsApres.queryPlanner.winningPlan.stage,
  etape_index: statsApres.queryPlanner.winningPlan.inputStage.stage,
  cles_index_examinees: statsApres.executionStats.totalKeysExamined,
  documents_examines: statsApres.executionStats.totalDocsExamined,
  documents_renvoyes: statsApres.executionStats.nReturned,
  temps_ms: statsApres.executionStats.executionTimeMillis
})

```

---

## 6. Atelier Pratique d'Auto-Évaluation (5 Défis)

Réalisez ces 5 vérifications dans `mongosh` pour valider votre maîtrise avant d'aborder le cours théorique sur les opérateurs (`02_COURS_FIND_FILTRES_ET_PROJECTIONS.md`) :

1. **Impact réseau des projections (`Object.bsonsize`) :**
Calculez la taille en octets du premier restaurant de `"Manhattan"` (`db.restaurants.findOne({ borough: "Manhattan" })`), puis comparez-la à celle du même document retourné avec la projection `{ name: 1, _id: 0 }`. Quel pourcentage de bande passante économise-t-on ?
2. **Taille du premier lot (*First Batch*) :**
Ouvrez un curseur sur tous les restaurants de `"Staten Island"` sans `.batchSize()`. Comparez le nombre total de restaurants dans ce quartier (`countDocuments`) avec `curseur.objsLeftInBatch()` après un premier `.next()`. Pourquoi ce nombre est-il inférieur à 101 ?
3. **Coût de la pagination profonde (`skip` / `limit`) :**
Exécutez `db.restaurants.find().skip(20000).limit(5).explain("executionStats")`. Observez la valeur de `totalDocsExamined` (`20 005`). Expliquez pourquoi `.skip(20000)` oblige MongoDB à lire les 20 000 premiers documents même s'ils ne sont pas affichés.
4. **Analyse d'un prédicat sur tableau imbriqué :**
Mesurez avec `.explain("executionStats")` la requête `db.restaurants.find({ "grades.score": { $gt: 80 } })`. Relevez `totalDocsExamined` et `nReturned`.
5. **Remise à zéro de l'environnement :**
Supprimez l'index de test créé à la section 5.2 via `db.restaurants.dropIndex({ restaurant_id: 1 })` afin de conserver une collection vierge pour le TP 1.

---

## 7. Ressources Complémentaires

* **Support officiel du cours (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 3.2 : Les B-arbres* (p. 13) — Comprendre la complexité $O(\log n)$ d'un index WiredTiger.
* *Chapitre 5.1 à 5.3* (pp. 21–22) — Modèle BSON, opérations CRUD et règle ESR pour les index composés.


* **Supports vidéo recommandés (YouTube) :**
* [Why MongoDB is So Fast: Understanding Cursors and Batching in MongoDB](https://www.youtube.com/watch?v=in4rMwVkUwQ) *(procademy — 13 min : fonctionnement visuel du premier lot de 101 documents, de `getMore` et de la gestion mémoire)*.
* [MongoDB CRUD Operations: Iterate Cursor in MongoDB Shell](https://www.youtube.com/watch?v=KZZRXslCTL4) *(Bogdan Stashchuk — 2 min : démonstration rapide de l'itération manuelle dans `mongosh`)*.
* [MongoDB Cursor vs Pagination | Process 1 Million Records in seconds](https://www.youtube.com/watch?v=mrMZd1h-fU8) *(ConquerTheFear — 13 min : benchmark comparant le streaming par curseur face à `skip`/`limit` sur de grands volumes)*.
