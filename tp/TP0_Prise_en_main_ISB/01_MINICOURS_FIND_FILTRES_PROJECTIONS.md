# Mini-Cours : Maîtrise Approfondie des Requêtes `find()`, Filtrages et Projections en MongoDB

**Module :** Bases de Données NoSQL — Master 1 Intelligence Artificielle  
**Enseignant :** Dr. Mohamed Mahmoud EL BENANY  
**Niveau :** Avancé — Fondements Théoriques & Ingénierie des Requêtes  

---

## 1. Architecture et Sémantique de la Méthode `find()`

Dans le modèle orienté documents de MongoDB, l'opération fondamentale de lecture repose sur la primitive `db.<collection>.find(query, projection)`. Contrairement à SQL où l'algèbre relationnelle impose une projection sur des colonnes fixes issues d'un schéma rigide, MongoDB évalue un **prédicat de sélection (filtre)** sur des arbres BSON hétérogènes, puis applique une **transformation structurelle (projection)** à la volée avant la sérialisation réseau.

### 1.1 Signature et Cycle de Vie d'un Curseur
```javascript
db.collection.find(
  <query>,       // Document BSON définissant le prédicat de sélection (clause WHERE)
  <projection>   // Document BSON définissant le masque de sortie (clause SELECT)
)
```

* **Évaluation paresseuse (*Lazy Evaluation*) :** `find()` ne retourne pas immédiatement un tableau de documents en mémoire, mais un **curseur** (`FindCursor`). Les documents sont rapatriés par lots (*batches*, par défaut 101 documents ou 1 Mo au premier lot, puis 4 Mo par lot suivant).
* **Immutabilité du curseur :** Les modificateurs tels que `.sort()`, `.skip()`, `.limit()` et `.projection()` doivent impérativement être chaînés *avant* la consommation du curseur (itération ou appel à `.toArray()`).
* **Pipeline d'exécution logique :** Quel que soit l'ordre syntaxique dans lequel vous chaînez vos méthodes dans `mongosh`, le moteur d'exécution de MongoDB applique toujours la séquence stricte suivante :
  $$\text{Filtrage } (\texttt{query}) \longrightarrow \text{Tri } (\texttt{sort}) \longrightarrow \text{Décalage } (\texttt{skip}) \longrightarrow \text{Limitation } (\texttt{limit}) \longrightarrow \text{Projection } (\texttt{projection})$$

---

## 2. Algèbre des Prédicats : Les Opérateurs de Filtrage

Un document filtre `{ champ: valeur }` teste l'égalité stricte (ou l'appartenance si `champ` est un tableau). Pour exprimer des prédicats complexes, MongoDB utilise des opérateurs préfixés par `$`.

### 2.1 Opérateurs de Comparaison et d'Ensemble

| Opérateur | Sémantique Mathématique | Exemple Syntaxique | Comportement sur Types BSON / Tableaux |
| :--- | :--- | :--- | :--- |
| `$eq` | $x = v$ | `{ age: { $eq: 22 } }` | Équivalent à `{ age: 22 }`. |
| `$ne` | $x \neq v$ | `{ filiere: { $ne: "IA" } }` | Inclut les documents où `filiere` est absent (`null` ou inexistant). |
| `$gt` / `$gte` | $x > v$ / $x \ge v$ | `{ score: { $gte: 14 } }` | Respecte l'ordre de comparaison BSON entre types différents. |
| `$lt` / `$lte` | $x < v$ / $x \le v$ | `{ year: { $lt: 2020 } }` | Optimisable par un parcours d'index B-Tree (*Index Range Scan*). |
| `$in` | $x \in \{v_1, \dots, v_k\}$ | `{ borough: { $in: ["Bronx", "Queens"] } }` | Disjonction optimisée ; préférer `$in` à une cascade de `$or`. |
| `$nin` | $x \notin \{v_1, \dots, v_k\}$ | `{ grade: { $nin: ["C", "Z"] } }` | Inclut également les documents ne possédant pas le champ. |

### 2.2 Logique Booléenne et Lois de De Morgan

* **Conjonction implicite (`AND`) :** Toute juxtaposition de clés dans un même objet BSON est évaluée comme un `ET` logique :
  ```javascript
  // Équivalent à : (borough == "Manhattan") AND (cuisine == "French")
  db.restaurants.find({ borough: "Manhattan", cuisine: "French" })
  ```
* **Conjonction explicite (`$and`) :** Obligatoire lorsque deux contraintes portent sur **la même clé** (en JSON/BSON, une clé dupliquée dans un même objet écraserait la précédente) :
  ```javascript
  db.movies.find({
    $and: [
      { year: { $gte: 2010 } },
      { year: { $lte: 2020 } }
    ]
  })
  // Forme contractée équivalente sur une même clé :
  db.movies.find({ year: { $gte: 2010, $lte: 2020 } })
  ```
* **Disjonction (`$or`) et Négation (`$not`, `$nor`) :**
  ```javascript
  // Négation d'un opérateur (n'affecte pas les documents où le champ est absent)
  db.restaurants.find({ "grades.score": { $not: { $gt: 10 } } })
  ```

### 2.3 Métadonnées Structurelles (`$exists` et `$type`)

Le caractère *schemaless* de MongoDB impose de savoir distinguer un champ explicitement positionné à `null` d'un champ physiquement absent du document BSON :

* `{ champ: null }` sélectionne **à la fois** les documents où `champ: null` **et** ceux où `champ` n'existe pas.
* `{ champ: { $exists: true, $ne: null } }` garantit la présence physique d'une valeur non nulle.
* `{ "address.zipcode": { $type: "string" } }` filtre selon le type BSON interne (`"double"`, `"string"`, `"object"`, `"array"`, `"bool"`, `"date"`, `"int"`).

### 2.4 Recherche par Expressions Régulières (`$regex`)

```javascript
// Recherche insensible à la casse ("i") avec ancrage de début ("^")
db.restaurants.find({ name: { $regex: "^Wil", $options: "i" } })
```
> **Note de performance (Indexation) :** Une expression régulière ancrée à gauche (`^Wil`) et sensible à la casse peut exploiter un index B-Tree standard par balayage de préfixe. À l'inverse, une regex non ancrée (`.*Cafe.*`) ou insensible à la casse (`$options: "i"`) force un balayage complet de la collection (*COLLSCAN*), sauf utilisation d'un index insensible à la casse (*Collation*).

---

## 3. Interrogation des Structures Imbriquées et des Tableaux

La puissance du modèle documentaire réside dans l'imbrication (*Embedding*). La navigation s'effectue via la **notation par points (*Dot Notation*)**, obligatoirement encadrée par des guillemets.

### 3.1 Sous-Documents (*Embedded Documents*)
```javascript
// Accès à une propriété imbriquée
db.restaurants.find({ "address.zipcode": "10019" })

// Accès à un indice précis d'un tableau (0-indexed)
db.restaurants.find({ "address.coord.1": { $gt: 40.88 } }) // Latitude > 40.88
```

### 3.2 Le Piège Sémantique des Tableaux de Sous-Documents (`$elemMatch`)

Considérons un restaurant ayant subi deux inspections distinctes dans son tableau `grades` :
```json
{
  "name": "Exemple Bistro",
  "grades": [
    { "grade": "A", "score": 12 },
    { "grade": "B", "score": 2 }
  ]
}
```
Observez la différence fondamentale entre ces deux requêtes :

1. **Filtrage indépendant (Sémantique existentielle croisée) :**
   ```javascript
   db.restaurants.find({ "grades.grade": "A", "grades.score": { $lte: 3 } })
   ```
   *Résultat :* **Match !** Le premier élément satisfait `grade: "A"` et le second satisfait `score <= 3`. Les deux conditions sont vérifiées par le tableau dans son ensemble, mais par **deux éléments différents**.

2. **Filtrage conjoint sur un même élément (`$elemMatch`) :**
   ```javascript
   db.restaurants.find({
     grades: { $elemMatch: { grade: "A", score: { $lte: 3 } } }
   })
   ```
   *Résultat :* **Aucun match !** `$elemMatch` impose qu'**un seul et même sous-document** du tableau satisfasse simultanément toutes les conditions spécifiées.

### 3.3 Opérateurs Dédiés aux Tableaux (`$all`, `$size`)

* **`$all` (Inclusion d'ensemble) :** Sélectionne les documents dont le tableau contient *au moins* tous les éléments spécifiés, indépendamment de leur ordre :
  ```javascript
  db.movies.find({ genres: { $all: ["Action", "Comedy"] } })
  ```
* **`$size` (Cardinalité exacte) :** Sélectionne les tableaux ayant une longueur exacte :
  ```javascript
  db.movies.find({ cast: { $size: 3 } }) // Films avec exactement 3 acteurs listés
  ```
  *(Limite : `$size` n'accepte pas de plage comme `{ $gt: 3 }`. Pour tester si un tableau a au moins 4 éléments, on vérifie l'existence de l'indice 3 : `{ "cast.3": { $exists: true } }`.)*

---

## 4. Ingénierie des Projections : Contrôle du Schéma de Sortie

La projection permet de réduire la bande passante réseau, l'empreinte mémoire côté client et d'obtenir des **requêtes couvertes (*Covered Queries*)**.

### 4.1 Règles d'Inclusion et d'Exclusion

* **Projection positive (Inclusion) :** Seuls les champs marqués `1` (ou `true`) sont retournés, **ainsi que `_id` par défaut** :
  ```javascript
  db.Etudiants.find({}, { nom: 1, prenom: 1, _id: 0 })
  ```
* **Projection négative (Exclusion) :** Tous les champs sont retournés **sauf** ceux marqués `0` (ou `false`) :
  ```javascript
  db.movies.find({}, { extract: 0, _id: 0 })
  ```
* **Règle d'exclusivité mutuelle :** Il est **strictement interdit** de mélanger des inclusions (`1`) et des exclusions (`0`) dans un même document de projection. **L'unique exception** concerne le champ `_id`, qui peut toujours être explicitement exclu (`_id: 0`) dans une projection d'inclusion.

### 4.2 Projections Avancées sur les Tableaux (`$slice` et `$elemMatch`)

MongoDB permet de tronquer ou filtrer le contenu d'un tableau directement lors de la phase de projection :

1. **Extraction par tranche (`$slice`) :**
   ```javascript
   // Retourne uniquement la 1ère inspection du tableau grades
   db.restaurants.find({ borough: "Bronx" }, { name: 1, grades: { $slice: 1 }, _id: 0 })

   // Retourne les 2 dernières inspections (indice négatif)
   db.restaurants.find({ borough: "Bronx" }, { name: 1, grades: { $slice: -2 }, _id: 0 })
   ```
2. **Projection conditionnelle (`$elemMatch` en projection) :**
   ```javascript
   // N'affiche dans le tableau grades QUE le premier élément ayant obtenu la note "C"
   db.restaurants.find(
     { "grades.grade": "C" },
     { name: 1, grades: { $elemMatch: { grade: "C" } }, _id: 0 }
   )
   ```

---

## 5. Optimisation : Vers les Requêtes Couvertes (*Covered Queries*)

Une **Covered Query** représente le niveau optimal de performance en lecture sous MongoDB : le moteur satisfait **100 % de la requête (filtrage ET projection)** uniquement en lisant les clés d'un index en RAM, sans jamais charger le document BSON complet depuis le moteur de stockage disque (WiredTiger).

Pour qu'une requête soit couverte par un index composé `{ borough: 1, name: 1 }` :
1. Tous les champs du filtre (`query`) doivent faire partie de l'index.
2. Tous les champs retournés dans la `projection` doivent faire partie de l'index.
3. Le champ `_id` **doit impérativement être exclu** (`_id: 0`) si `_id` n'est pas dans l'index.

```javascript
// Exemple d'analyse d'exécution avec explain("executionStats")
db.restaurants.find(
  { borough: "Manhattan" },
  { name: 1, _id: 0 }
).explain("executionStats")
// Si totalDocsExamined == 0 et totalKeysExamined > 0 => Requête 100% couverte !
```

---

## 6. Synthèse

| Objectif | Idiome MongoDB Recommandé |
| :--- | :--- |
| Égalité sur plusieurs valeurs | `{ champ: { $in: [v1, v2] } }` |
| Intervalle sur un même champ | `{ champ: { $gte: min, $lte: max } }` |
| Condition multiple sur un même objet d'un tableau | `{ tab: { $elemMatch: { k1: v1, k2: v2 } } }` |
| Présence simultanée de plusieurs valeurs dans un tableau | `{ tab: { $all: [v1, v2] } }` |
| Vérifier qu'un tableau a au moins $N$ éléments | `{ "tab.<N-1>": { $exists: true } }` |
| Masquer `_id` et sélectionner $k$ champs | `{ c1: 1, c2: 1, _id: 0 }` |
| Limiter le nombre d'éléments d'un tableau retourné | `{ tab: { $slice: 1 }, _id: 0 }` |