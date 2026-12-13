# Module 02 : Cours Approfondi — Maîtrise des Requêtes `find()`, Filtrages, Structures Imbriquées et Projections en MongoDB

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Prérequis :**  
* Module 00 (`00_INSTALLATION_ET_IMPORT_DOCKER.md`) : Base `isb` peuplée (`restaurants` et `movies`).  
* Module 01 (`01_PREREQUIS_INTERNES_CURSEURS_EXPLAIN.md`) : Anatomie BSON, curseurs et `.explain()`.  
**Références au support officiel (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 3 — Stockage et indexation : Les B-arbres* (Section 3.2, p. 13)
* *Chapitre 5 — Bases orientées documents : MongoDB* (Sections 5.1 à 5.3, pp. 21–22)
* *Travaux Dirigés 3 — Exercices TD 3.2 et TD 3.3* (Séance S10, pp. 49–50)
* *Travaux Pratiques 1.2 — Exercice TP 1.4* (Séance S11, p. 60)
* *Travaux Pratiques 2.2 — Index et plans d'exécution* (Séance S13, p. 63)
* *Annexe A.2 — Aide-mémoire comparatif* (p. 72) & *Annexe B — Exercice B.3* (p. 73)

---

## Objectifs Pédagogiques de ce Cours

En lien direct avec les objectifs d'apprentissage **n° 05** (*modéliser des données orientées documents à partir des requêtes*) et **n° 06** (*écrire des requêtes avec le langage de requête de MongoDB*) du syllabus (p. iii), ce cours de référence vous permet de :
1. Maîtriser l'architecture interne et le pipeline d'exécution logique de la méthode `db.<collection>.find(query, projection)`.
2. Formuler des prédicats complexes à l'aide des opérateurs de comparaison, d'ensemble, de logique booléenne, de métadonnées BSON et d'expressions régulières.
3. Éviter les pièges sémantiques liés à l'interrogation des sous-documents et des tableaux (`$elemMatch`, `$all`, `$size`).
4. Concevoir des projections optimisées (inclusion, exclusion, `$slice`, `$elemMatch` en projection) afin d'aboutir à des **requêtes couvertes (*Covered Queries*)**.

---

## 1. Architecture et Sémantique de la Méthode `find()`

Dans le modèle orienté documents de MongoDB (Chapitre 5, sections 5.1–5.2, pp. 21–22), l'opération fondamentale de lecture repose sur la primitive `db.<collection>.find(query, projection)`. Contrairement à SQL où l'algèbre relationnelle impose une projection sur des colonnes fixes issues d'un schéma rigide, MongoDB évalue un **prédicat de sélection (filtre)** sur des arbres BSON hétérogènes, puis applique une **transformation structurelle (projection)** à la volée avant la sérialisation réseau.

### 1.1 Signature et Cycle de Vie d'un Curseur
```javascript
db.<collection>.find(
  <query>,       // Document BSON définissant le prédicat de sélection (équivalent du WHERE SQL)
  <projection>   // Document BSON définissant le masque de sortie (équivalent du SELECT SQL)
)

```

* **Évaluation paresseuse (*Lazy Evaluation*) :** `find()` ne retourne pas immédiatement un tableau de documents en mémoire, mais un **curseur** (`FindCursor`). Les documents sont rapatriés par lots (*batches*, par défaut 101 documents ou 1 Mo au premier lot, puis 4 Mo par lot suivant — cf. Module 01, section 4).
* **Immutabilité avant consommation :** Les modificateurs tels que `.sort()`, `.skip()`, `.limit()` et `.batchSize()` doivent impérativement être chaînés *avant* la consommation du curseur (itération ou appel à `.toArray()`).
* **Pipeline d'exécution logique :** Quel que soit l'ordre syntaxique dans lequel vous chaînez vos méthodes dans `mongosh` (par exemple `.limit(5).sort({ name: 1 })`), le moteur d'exécution de MongoDB applique **toujours** la séquence stricte suivante :

$$\text{1. Filtrage } (\texttt{query}) \longrightarrow \text{2. Tri } (\texttt{sort}) \longrightarrow \text{3. Décalage } (\texttt{skip}) \longrightarrow \text{4. Limitation } (\texttt{limit}) \longrightarrow \text{5. Projection } (\texttt{projection})$$

---

## 2. Algèbre des Prédicats : Les Opérateurs de Filtrage

Un document filtre `{ champ: valeur }` teste l'égalité stricte (ou l'appartenance si `champ` est un tableau). Pour exprimer des prédicats complexes (Chapitre 5.2, Programme 5.2, p. 22), MongoDB utilise des opérateurs préfixés par `$`.

### 2.1 Opérateurs de Comparaison et d'Ensemble

| Opérateur | Sémantique Mathématique | Exemple Syntaxique (`isb`) | Comportement sur Types BSON / Tableaux |
| --- | --- | --- | --- |
| **`$eq`** | $x = v$ | `{ year: { $eq: 2015 } }` | Équivalent à `{ year: 2015 }`. |
| **`$ne`** | $x \neq v$ | `{ borough: { $ne: "Manhattan" } }` | Inclut également les documents où `borough` est absent (`null` ou inexistant). |
| **`$gt` / `$gte**` | $x > v$ / $x \ge v$ | `{ year: { $gte: 2010 } }` | Respecte l'ordre de comparaison BSON entre types différents. |
| **`$lt` / `$lte**` | $x < v$ / $x \le v$ | `{ "grades.score": { $lt: 10 } }` | Optimisable par un parcours d'index B-arbre (*Index Range Scan*, Chap. 3.2). |
| **`$in`** | $x \in \{v_1, \dots, v_k\}$ | `{ borough: { $in: ["Bronx", "Queens"] } }` | Disjonction optimisée ; préférer `$in` à une cascade de `$or` sur un même champ. |
| **`$nin`** | $x \notin \{v_1, \dots, v_k\}$ | `{ cuisine: { $nin: ["American ", "Irish"] } }` | Inclut également les documents ne possédant pas le champ. |

### 2.2 Logique Booléenne et Lois de De Morgan

* **Conjonction implicite (`AND`) :** Toute juxtaposition de clés dans un même objet BSON est évaluée comme un `ET` logique :
```javascript
// Équivalent à : (borough == "Manhattan") AND (cuisine == "French")
db.restaurants.find({ borough: "Manhattan", cuisine: "French" })

```


* **Conjonction explicite (`$and`) :** Obligatoire lorsque deux contraintes distinctes portent sur **la même clé** (en JSON/BSON, une clé dupliquée dans un même objet écraserait la précédente) :
```javascript
db.movies.find({
  $and: [
    { year: { $gte: 2010 } }, { year: {$lte: 2020 } }
  ]
})
// Forme contractée équivalente sur une même clé (recommandée) :
db.movies.find({ year: { $gte: 2010,$lte: 2020 } })

```


* **Disjonction (`$or`) et Négation (`$not`, `$nor`) :**
```javascript
// Disjonction : restaurants situés à Staten Island OU servant de la cuisine italienne
db.restaurants.find({
  $or: [ { borough: "Staten Island" }, { cuisine: "Italian" } ]
})

// Négation d'un opérateur (inclut les documents où le champ est absent)
db.restaurants.find({ "grades.score": { $not: { $gt: 10 } } })

```



### 2.3 Métadonnées Structurelles (`$exists` et `$type`)

Le caractère *schemaless* (schéma flexible, Chapitre 5.1, p. 21) de MongoDB impose de savoir distinguer un champ explicitement positionné à `null` d'un champ physiquement absent du document BSON :

* `{ extract: null }` sélectionne **à la fois** les documents où `extract: null` **et** ceux où `extract` est physiquement absent.
* `{ extract: { $exists: true, $ne: null } }` garantit la **présence physique** du champ avec une valeur non nulle.
* `{ "address.zipcode": { $type: "string" } }` filtre selon le type BSON interne (`"double"`, `"string"`, `"object"`, `"array"`, `"bool"`, `"date"`, `"int"`).

### 2.4 Recherche par Expressions Régulières (`$regex`)

```javascript
// Recherche insensible à la casse ("i") avec ancrage de début ("^")
db.restaurants.find({ name: { $regex: "^Wil", $options: "i" } })

```

> **Note de performance (Indexation — Chapitre 3.2 & 5.3) :** Une expression régulière ancrée à gauche (`^Wil`) et sensible à la casse peut exploiter un index B-arbre standard par balayage de préfixe (*Index Range Scan*). À l'inverse, une regex non ancrée (`.*Cafe.*`) ou insensible à la casse (`$options: "i"`) force un balayage complet de la collection (`COLLSCAN`), sauf utilisation d'un index avec *collation* insensible à la casse.

---

## 3. Interrogation des Structures Imbriquées et des Tableaux

La puissance du modèle documentaire réside dans l'imbrication (*Embedding*, Chapitre 1.3 & Chapitre 5.5, p. 23 : *« Les données lues ensemble doivent être stockées ensemble »*). La navigation s'effectue via la **notation par points (*Dot Notation*)**, obligatoirement encadrée par des guillemets.

### 3.1 Sous-Documents et Indices de Tableaux (*Embedded Documents*)

```javascript
// Accès à une propriété imbriquée dans le sous-document address
db.restaurants.find({ "address.zipcode": "10019" })

// Accès à un indice précis d'un tableau (0-indexed : indice 1 = latitude)
db.restaurants.find({ "address.coord.1": { $gt: 40.88 } })

```

### 3.2 Le Piège Sémantique des Tableaux de Sous-Documents (`$elemMatch`)

*(Notion clé évaluée au TD 3.2b, p. 49–50, et à l'examen type Annexe B.3, p. 73.)*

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

*(Voir aussi Exercice TP 1.4 c et d, p. 60.)*

* **`$all` (Inclusion d'ensemble) :** Sélectionne les documents dont le tableau contient *au moins* tous les éléments spécifiés, indépendamment de leur ordre :
```javascript
// Films appartenant à la fois aux genres Action et Comedy
db.movies.find({ genres: { $all: ["Action", "Comedy"] } })

```


* **`$size` (Cardinalité exacte) :** Sélectionne les tableaux ayant une longueur exacte :
```javascript
// Films ayant exactement 3 acteurs listés dans le tableau cast
db.movies.find({ cast: { $size: 3 } })

```


> **Astuce d'ingénierie (TP 1.4d, p. 60) :** L'opérateur `$size` n'accepte pas de plage (comme `{ $gt: 3 }`). Pour tester si un tableau possède **au moins $N$ éléments** (par exemple au moins 4 acteurs), on vérifie l'existence de l'indice $N - 1$ :
> ```javascript
> db.movies.find({ "cast.3": { $exists: true } })
> 
> ```
> 
> 



---

## 4. Ingénierie des Projections : Contrôle du Schéma de Sortie

Comme observé au **Module 01 (Défi 1)** avec `Object.bsonsize()`, projeter uniquement les champs nécessaires réduit drastiquement la bande passante réseau, l'empreinte mémoire côté client et permet d'obtenir des **requêtes couvertes (*Covered Queries*)**.

### 4.1 Règles d'Inclusion et d'Exclusion

* **Projection positive (Inclusion) :** Seuls les champs marqués `1` (ou `true`) sont retournés, **ainsi que `_id` par défaut** :
```javascript
db.restaurants.find({}, { name: 1, cuisine: 1, _id: 0 })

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
// N'affiche dans le tableau grades QUE le premier sous-document ayant obtenu la note "C"
db.restaurants.find(
  { "grades.grade": "C" },
  { name: 1, grades: { $elemMatch: { grade: "C" } }, _id: 0 }
)

```



---

## 5. Optimisation : Règle ESR et Requêtes Couvertes (*Covered Queries*)

*(En lien avec le Chapitre 5.3, p. 22, le TD 3.3, p. 50, et le TP 2.2, p. 63.)*

### 5.1 Rappel de la Règle ESR pour les Index Composés

Pour concevoir un index composé optimal, on ordonne ses clés selon la règle **ESR** :

1. **E (Equality) :** Les champs filtrés par égalité stricte en premier.
2. **S (Sort) :** Les champs utilisés dans `.sort()` ensuite (pour éviter une étape coûteuse de tri en mémoire `SORT`).
3. **R (Range) :** Les champs filtrés par intervalle (`$gt`, `$lt`, `$in`, `$regex`) en dernier.

### 5.2 Les Requêtes Couvertes (*Covered Queries*)

Une **Covered Query** représente le niveau optimal de performance en lecture sous MongoDB : le moteur satisfait **100 % de la requête (filtrage ET projection)** uniquement en lisant les clés d'un index B-arbre en RAM, sans jamais charger le document BSON complet depuis le stockage disque (`FETCH` évité).

Pour qu'une requête soit couverte par un index composé `{ borough: 1, name: 1 }` :

1. Tous les champs du filtre (`query`) doivent faire partie de l'index.
2. Tous les champs retournés dans la `projection` doivent faire partie de l'index.
3. Le champ `_id` **doit impérativement être exclu** (`_id: 0`) s'il n'est pas inclus dans l'index.

```javascript
// 1. Créer l'index composé couvrant le filtre (borough) et la projection (name)
db.restaurants.createIndex({ borough: 1, name: 1 })

// 2. Exécuter la requête couverte et vérifier le plan avec explain("executionStats")
db.restaurants.find(
  { borough: "Manhattan" },
  { name: 1, _id: 0 }
).explain("executionStats")

// Résultat attendu :
// - stage: "PROJECTION_COVERED" (ou "IXSCAN" sans étape "FETCH")
// - totalDocsExamined: 0  (aucun document lu sur disque !)
// - totalKeysExamined > 0

```

---

## 6. Synthèse des Idiomes MongoDB

| Objectif de Requête | Idiome MongoDB Recommandé | Référence Support |
| --- | --- | --- |
| Égalité sur plusieurs valeurs | `{ champ: { $in: [v1, v2] } }` | Chap. 5.2 (p. 22) |
| Intervalle sur un même champ | `{ champ: { $gte: min, $lte: max } }` | Chap. 5.2 (p. 22) |
| Condition multiple sur un même objet d'un tableau | `{ tab: { $elemMatch: { k1: v1, k2: v2 } } }` | TD 3.2b (p. 50) / Annexe B.3 (p. 73) |
| Présence simultanée de plusieurs valeurs dans un tableau | `{ tab: { $all: [v1, v2] } }` | TP 1.4c (p. 60) |
| Vérifier qu'un tableau a au moins $N$ éléments | `{ "tab.<N-1>": { $exists: true } }` | TP 1.4d (p. 60) |
| Masquer `_id` et sélectionner $k$ champs | `{ c1: 1, c2: 1, _id: 0 }` | Chap. 5.2 (p. 22) |
| Limiter le nombre d'éléments d'un tableau retourné | `{ tab: { $slice: 1 }, _id: 0 }` | TD 3.1c (p. 49) |
| Ordre des clés d'un index composé | **E**quality $\rightarrow$ **S**ort $\rightarrow$ **R**ange | Chap. 5.3 (p. 22) / TD 3.3a (p. 50) |