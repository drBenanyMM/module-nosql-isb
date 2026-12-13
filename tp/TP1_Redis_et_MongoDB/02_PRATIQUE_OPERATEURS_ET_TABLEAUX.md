# Module 04 : Travaux Pratiques 2 — Opérateurs Avancés, Structures Imbriquées et Tableaux (`$elemMatch`, `$all`, `$size`, `$slice`)

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Prérequis :**  
* Module 00 (`00_INSTALLATION_ET_IMPORT_DOCKER.md`) : Base `isb` peuplée (`restaurants` et `movies`).  
* Module 02 (`02_COURS_FIND_FILTRES_ET_PROJECTIONS.md`) : Sections 2, 3 et 4 (Opérateurs, tableaux et projections avancées).  
* Module 03 (`03_TP1_PRATIQUE_FIND_TRI_PAGINATION.md`) : Maîtrise de base de `find()`, `.sort()`, `.skip()`, `.limit()`.  
**Références au support officiel (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 5 — Bases orientées documents : Opérations CRUD* (Section 5.2, Programme 5.2, p. 22)
* *Travaux Dirigés 3 — Exercice TD 3.2b* (Séance S10, pp. 49–50)
* *Travaux Pratiques 1.2 — Exercices TP 1.4c et TP 1.4d* (Séance S11, p. 60)
* *Annexe B — Sujet d'examen type : Exercice B.3* (p. 73)

---

## 1. Objectifs Pédagogiques de ce TP

En préparation directe des exercices **TD 3.2b** (p. 50), **TP 1.4c–d** (p. 60) et de l'**Exercice d'examen B.3** (p. 73) du support officiel, cette séance pratique vous permet de :
1. Combiner les opérateurs de comparaison (`$gt`, `$lte`, `$in`, `$nin`), de logique booléenne (`$or`, `$not`), d'existence (`$exists`) et de recherche textuelle (`$regex`).
2. Interroger des sous-documents imbriqués et des indices précis de tableaux par **notation par points (*Dot Notation*)**.
3. Maîtriser la différence sémantique cruciale entre un filtrage indépendant sur tableau et un filtrage conjoint sur un **même élément** via **`$elemMatch`**.
4. Utiliser les opérateurs dédiés aux tableaux (**`$all`**, **`$size`**, et l'astuce d'indexation `"tableau.<N-1>": { $exists: true }`**) ainsi que les projections avancées (**`$slice`**).

---

## 2. Rappel Méthodologique : Le Piège de `$elemMatch`

*(Cf. Module 02, Section 3.2, TD 3.2b p. 50 et Annexe B.3 p. 73)*

Lorsque vous interrogez un tableau d'objets (comme le tableau `grades` dans `restaurants` ou `lignes` dans `commandes`) :
* **Sans `$elemMatch` :** `{ "grades.grade": "A", "grades.score": { $lte: 3 } }` sélectionne un restaurant dès qu'**un** élément du tableau a `grade: "A"` et qu'**un (autre)** élément a `score <= 3`.
* **Avec `$elemMatch` :** `{ grades: { $elemMatch: { grade: "A", score: { $lte: 3 } } } }` exige qu'**un seul et même sous-document** du tableau vérifie simultanément les deux conditions.

---

## 3. Énoncés des Exercices Pratiques (À réaliser dans `mongosh`)

Connectez-vous à votre conteneur `isb-mongodb` et sélectionnez la base `isb` (`use isb`). Rédigez et exécutez les 7 requêtes suivantes **avant** de consulter la correction à la section 4.

### Exercice 1 : Ensemble de valeurs et négation (`restaurants`)
Afficher le nom (`name`), le quartier (`borough`) et la cuisine (`cuisine`) — sans `_id` — des **5 premiers restaurants** situés dans le **`Bronx` ou le `Queens`**, dont la cuisine **n'est pas** `"American "` (notez l'espace final dans le dataset) ni `"Chinese"`.

### Exercice 2 : Expressions régulières et métadonnées (`restaurants` & `movies`)
1. **(`restaurants`)** Afficher le nom (`name`) et le quartier (`borough`) — sans `_id` — des restaurants dont le nom **commence par `"Cafe"` ou `"Café"`** (insensible à la casse), triés par nom croissant (`1`), limités à **5 résultats**.
2. **(`movies`)** Afficher le titre (`title`) et l'année (`year`) — sans `_id` — des **5 films les plus récents** qui possèdent bien un résumé (`extract` présent et non nul).

### Exercice 3 : Coordonnées géographiques et notation par points (`restaurants`)
Dans la collection `restaurants`, le champ `address.coord` est un tableau `[longitude, latitude]`.  
Afficher le nom (`name`), la rue (`address.street`) et les coordonnées (`address.coord`) — sans `_id` — des **5 premiers restaurants** situés au nord de la latitude **`40.88`** (`coord` à l'indice `1`) et dont le code postal (`address.zipcode`) est `"10463"`.

### Exercice 4 : Le piège sémantique de `$elemMatch` (`restaurants`)
Afficher le nom (`name`), le quartier (`borough`) et le tableau `grades` — sans `_id` — des **5 premiers restaurants** ayant obtenu lors d'**une même inspection** une note (`grade`) égale à **`"B"`** avec un score (`score`) **inférieur ou égal à `15`**.  
*(Comparez ensuite le nombre de documents trouvés via `.countDocuments()` avec et sans `$elemMatch` !)*

### Exercice 5 : Inclusion d'ensemble dans un tableau avec `$all` (`movies`)
*(Inspiration : Exercice TP 1.4c, p. 60)*  
Afficher le titre (`title`), l'année (`year`) et les genres (`genres`) — sans `_id` — des **5 premiers films** appartenant **simultanément** aux genres **`"Action"`**, **`"Adventure"`** et **`"Sci-Fi"`**, sortis à partir de **2015** (`year >= 2015`).

### Exercice 6 : Cardinalité d'un tableau avec `$size` et `$exists` (`movies`)
*(Inspiration : Exercice TP 1.4d, p. 60)*  
1. Afficher le titre (`title`) et la distribution (`cast`) — sans `_id` — des **5 premiers films** de **2018** ayant **exactement 2 acteurs** listés dans le tableau `cast`.
2. Afficher le titre (`title`) et l'année (`year`) — sans `_id` — des **5 premiers films** de **2018** ayant **au moins 6 acteurs** dans `cast` (sans utiliser `$expr`).

### Exercice 7 : Projection avancée sur tableau avec `$slice` (`restaurants`)
*(Inspiration : Exercice TD 3.1c, p. 49)*  
Afficher le nom (`name`) et **uniquement les 2 dernières inspections** du tableau `grades` (sans `_id`) des **5 premiers restaurants** du quartier **`Manhattan`** servant de la cuisine **`Italian`**.

---

## 4. Correction Détaillée et Analyse Technique

### Correction Exercice 1 : Ensemble et négation (`restaurants`)
```javascript
db.restaurants.find(
  {
    borough: { $in: ["Bronx", "Queens"] },
    cuisine: { $nin: ["American ", "Chinese"] }
  },
  { name: 1, borough: 1, cuisine: 1, _id: 0 }
).limit(5)

```

* **Points clés :**
* `$in` remplace avantageusement une clause `$or` portant sur le même attribut (`borough`).
* `$nin` exclut les valeurs listées (et inclurait d'éventuels documents où le champ `cuisine` serait absent).



---

### Correction Exercice 2 : Expressions régulières et métadonnées

```javascript
// 1. Recherche par expression régulière ancrée au début (^) et insensible à la casse ("i")
db.restaurants.find(
  { name: { $regex: "^Caf[eé]", $options: "i" } },
  { name: 1, borough: 1, _id: 0 }
)
.sort({ name: 1 })
.limit(5)

// 2. Vérification de présence physique et de valeur non nulle
db.movies.find(
  { extract: { $exists: true,$ne: null } },
  { title: 1, year: 1, _id: 0 }
)
.sort({ year: -1 })
.limit(5)

```

* **Points clés :**
* La classe de caractères `[eé]` permet de capturer aussi bien `"Cafe"` que `"Café"`.
* L'association `{ $exists: true, $ne: null }` évite le piège de `{ extract: null }` qui matcherait les documents dépourvus du champ `extract` (Module 02, Section 2.3).



---

### Correction Exercice 3 : Coordonnées géographiques (`restaurants`)

```javascript
db.restaurants.find(
  {
    "address.coord.1": { $gt: 40.88 },
    "address.zipcode": "10463"
  },
  { name: 1, "address.street": 1, "address.coord": 1, _id: 0 }
).limit(5)

```

* **Points clés :**
* Les tableaux BSON sont indexés à partir de `0` : `"address.coord.0"` désigne la longitude et `"address.coord.1"` désigne la latitude.



---

### Correction Exercice 4 : Filtrage conjoint via `$elemMatch` (`restaurants`)

```javascript
db.restaurants.find(
  {
    grades: {
      $elemMatch: {
        grade: "B",
        score: { $lte: 15 }
      }
    }
  },
  { name: 1, borough: 1, grades: 1, _id: 0 }
).limit(5)

```

* **Vérification comparative (impact de `$elemMatch`) :**
```javascript
// Sans $elemMatch (croisement possible entre deux inspections distinctes) :
db.restaurants.countDocuments({ "grades.grade": "B", "grades.score": { $lte: 15 } })

// Avec $elemMatch (les deux conditions sur la MÊME inspection) :
db.restaurants.countDocuments({ grades: { $elemMatch: { grade: "B", score: { $lte: 15 } } } })

```


Vous constaterez que la requête sans `$elemMatch` renvoie beaucoup plus de documents car presque tous les restaurants ayant eu un `"B"` ont aussi eu un score $\le 15$ lors d'une *autre* inspection notée `"A"`.

---

### Correction Exercice 5 : Inclusion d'ensemble avec `$all` (`movies`)

```javascript
db.movies.find(
  {
    genres: { $all: ["Action", "Adventure", "Sci-Fi"] },
    year: { $gte: 2015 }
  },
  { title: 1, year: 1, genres: 1, _id: 0 }
).limit(5)

```

* **Points clés :**
* Contrairement à `{ genres: ["Action", "Adventure", "Sci-Fi"] }` qui imposerait une égalité exacte du tableau (taille 3 et ordre strict), `$all` vérifie simplement que ces 3 éléments sont présents dans `genres`, quel que soit leur ordre ou le nombre total de genres du film.



---

### Correction Exercice 6 : Cardinalité de tableau (`movies`)

```javascript
// 1. Longueur exacte de 2 éléments avec $size
db.movies.find(
  { year: 2018, cast: { $size: 2 } },
  { title: 1, cast: 1, _id: 0 }
).limit(5)

// 2. Au moins 6 éléments en vérifiant l'existence de l'indice 5 (0-indexed)
db.movies.find(
  { year: 2018, "cast.5": { $exists: true } },
  { title: 1, year: 1, _id: 0 }
).limit(5)

```

* **Points clés :**
* Comme souligné dans le corrigé officiel de l'**Exercice TP 1.4d** (p. 60), tester `"cast.5": { $exists: true }` est l'idiome standard le plus performant pour vérifier qu'un tableau contient au moins 6 éléments, car `$size` n'accepte pas d'opérateurs d'inégalité (`$gte`).



---

### Correction Exercice 7 : Projection par tranche avec `$slice` (`restaurants`)

```javascript
db.restaurants.find(
  { borough: "Manhattan", cuisine: "Italian" },
  { name: 1, grades: { $slice: -2 }, _id: 0 }
).limit(5)

```

* **Points clés :**
* Un entier positif `{ $slice: 2 }` extrait les 2 premiers éléments du tableau ; un entier négatif `{ $slice: -2 }` extrait les **2 derniers éléments**.
* Ce mécanisme est à la base du patron de conception **Sous-ensemble (*Subset Pattern*)** présenté au Chapitre 5.5.1 (p. 24) et au TD 3.1c (p. 49).



---

## 5. Préparation à l'Examen et aux Séances Suivantes

* **Entraînement type Examen (Annexe B.3, p. 73) :** Vous disposez désormais de toutes les compétences requises pour résoudre intégralement la question **a)** et la question **b)** de l'Exercice B.3 du sujet d'examen type sur la collection `etudiants`.
* **Prochaine étape du cours (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 5.2 (p. 22) & TP 1.4e–f (p. 60) :* Opérations d'écriture et de mise à jour atomiques (`insertOne`, `updateOne`, `updateMany` avec `$set`, `$inc`, `$push`, `$addToSet`, `deleteMany`) et validation de schéma `$jsonSchema` (Chapitre 5.6, p. 24 & TP 1.5, p. 60).
* *Chapitre 5.4 (p. 23) & TP 2.1 (p. 63) :* Le pipeline d'agrégation (`$match`, `$unwind`, `$group`, `$project`, `$lookup`).
