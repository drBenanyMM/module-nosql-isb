# Module 03 : Travaux Pratiques 1 — Maîtrise de `find()`, Projections, Tris et Pagination en MongoDB

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Prérequis :**  
* Module 00 (`00_INSTALLATION_ET_IMPORT_DOCKER.md`) : Base `isb` peuplée (`restaurants` et `movies`).  
* Module 01 (`01_PREREQUIS_INTERNES_CURSEURS_EXPLAIN.md`) : Curseurs (`FindCursor`) et `.explain()`.  
* Module 02 (`02_COURS_FIND_FILTRES_ET_PROJECTIONS.md`) : Section 1 (Architecture de `find()`) et Section 4 (Projections).  
**Références au support officiel (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 5 — Bases orientées documents : Opérations CRUD* (Section 5.2, Programme 5.2, p. 22)
* *Travaux Dirigés 3 — Exercice TD 3.2a* (Séance S10, p. 49)
* *Travaux Pratiques 1.2 — MongoDB : chargement et requêtes* (Séance S11, Exercice TP 1.4b, p. 60)
* *Annexe A.2 — Aide-mémoire comparatif* (p. 72)

---

## 1. Objectifs Pédagogiques de ce TP

En préparation directe de l'**Exercice TP 1.4** (p. 60) et de l'**Exercice TD 3.2** (p. 49) du support de cours, cette séance pratique vous permet de :
1. Traduire un besoin métier en une requête `db.<collection>.find(query, projection)`.
2. Appliquer les règles de **projection positive** (inclusion) et de **projection négative** (exclusion), notamment le masquage explicite de `_id` (`_id: 0`).
3. Chaîner les modificateurs de curseur (`.sort()`, `.skip()`, `.limit()`) en respectant l'ordre d'exécution interne du moteur MongoDB.
4. Implémenter une **pagination fiable** et un **tri multi-critères** sur les collections `restaurants` et `movies`.

---

## 2. Rappel Méthodologique : Le Pipeline Logique de `find()`

Avant d'écrire vos requêtes, gardez à l'esprit la séquence stricte d'exécution appliquée par MongoDB (cf. Module 02, Section 1.1 & Chapitre 5.2, Programme 5.2, p. 22) :

$$\text{1. Filtrage } (\texttt{query}) \longrightarrow \text{2. Tri } (\texttt{sort}) \longrightarrow \text{3. Décalage } (\texttt{skip}) \longrightarrow \text{4. Limitation } (\texttt{limit}) \longrightarrow \text{5. Projection } (\texttt{projection})$$

### Exemple de référence décortiqué
* **Énoncé métier :** *« Afficher uniquement le nom (`name`) et le type de cuisine (`cuisine`) — sans l'identifiant `_id` — des **3 restaurants situés à Manhattan**, triés par ordre alphabétique croissant selon leur nom, **en ignorant les 2 premiers résultats**. »*

```javascript
db.restaurants.find(
  { borough: "Manhattan" },       // Étape 1 : Filtre (clause WHERE) sur le quartier Manhattan
  { name: 1, cuisine: 1, _id: 0 } // Étape 5 : Projection positive + exclusion explicite de _id
)
.sort({ name: 1 })                // Étape 2 : Tri alphabétique croissant (1 = ASC, -1 = DESC)
.skip(2)                          // Étape 3 : Décalage (ignore les 2 premiers résultats triés)
.limit(3)                         // Étape 4 : Limitation (conserve les 3 résultats suivants)

```

---

## 3. Énoncés des Exercices Pratiques (À réaliser dans `mongosh`)

Connectez-vous à votre conteneur `isb-mongodb` et sélectionnez la base `isb` (`use isb`). Rédigez et testez les 5 requêtes suivantes **avant** de consulter la correction à la section 4.

### Exercice 1 : Filtrage simple et notation par points (`restaurants`)

Afficher uniquement le nom (`name`) et le code postal (`address.zipcode`) — sans l'identifiant `_id` — des **5 premiers restaurants de cuisine française (`French`)**, triés par nom décroissant (`-1`).

### Exercice 2 : Pagination de résultats (`movies`)

Afficher uniquement le titre (`title`) et l'année de sortie (`year`) — sans `_id` — des films sortis en **2015**, triés par titre par ordre alphabétique croissant, en affichant uniquement **les résultats 6 à 10** (c'est-à-dire la 2ᵉ page de 5 résultats).

### Exercice 3 : Ordre d'exécution du pipeline (`restaurants`)

Afficher uniquement l'identifiant du restaurant (`restaurant_id`) et son nom (`name`) — en masquant `_id` — des **4 premiers restaurants du quartier `Bronx**`, triés par `restaurant_id` croissant, après avoir ignoré le tout premier résultat.

### Exercice 4 : Projection négative par exclusion (`movies`)

Afficher toutes les informations **sauf** l'identifiant `_id` et le résumé (`extract`) des **3 films les plus récents** (triés par `year` décroissant).

### Exercice 5 : Tri multi-critères (`restaurants`)

Afficher uniquement le quartier (`borough`), le nom (`name`) et la cuisine (`cuisine`) — sans `_id` — de **6 restaurants**, triés d'abord par quartier croissant (`1`), puis par nom décroissant (`-1`), en sautant les 10 premiers résultats.

---

## 4. Correction Détaillée et Analyse Technique

### Correction Exercice 1 : Cuisine française (`restaurants`)

```javascript
db.restaurants.find(
  { cuisine: "French" },
  { name: 1, "address.zipcode": 1, _id: 0 }
)
.sort({ name: -1 })
.limit(5)

```

* **Points clés :**
* **Notation par points (*Dot Notation*) :** Le champ `zipcode` étant imbriqué à l'intérieur du sous-document `address`, le chemin `"address.zipcode"` doit obligatoirement être entouré de guillemets.
* **Ordre décroissant :** La valeur `-1` dans `.sort({ name: -1 })` trie les chaînes de caractères de `Z` vers `A`.



---

### Correction Exercice 2 : Pagination de films (`movies`)

```javascript
db.movies.find(
  { year: 2015 },
  { title: 1, year: 1, _id: 0 }
)
.sort({ title: 1 })
.skip(5)
.limit(5)

```

* **Points clés :**
* **Formule standard de pagination :** Pour afficher la page $P$ avec une taille de page de $N$ éléments, on applique `.skip((P - 1) * N).limit(N)`. Ici, pour la page 2 de 5 films : $(2 - 1) \times 5 = 5$ documents ignorés, puis 5 affichés (les positions 6, 7, 8, 9 et 10).
* *Rappel performance (cf. Module 01, Défi 3) :* Sur de très grands décalages (`skip`), MongoDB doit tout de même parcourir tous les documents ignorés.



---

### Correction Exercice 3 : Quartier du Bronx (`restaurants`)

```javascript
db.restaurants.find(
  { borough: "Bronx" },
  { restaurant_id: 1, name: 1, _id: 0 }
)
.sort({ restaurant_id: 1 })
.skip(1)
.limit(4)

```

* **Points clés :**
* **Indépendance de l'ordre d'écriture :** Même si vous aviez écrit `.limit(4).skip(1)`, le moteur MongoDB aurait toujours exécuté le tri (`.sort`), puis le décalage (`.skip(1)`), et enfin le plafonnement (`.limit(4)`).



---

### Correction Exercice 4 : Exclusion de champs (`movies`)

```javascript
db.movies.find(
  {},
  { extract: 0, _id: 0 }
)
.sort({ year: -1 })
.limit(3)

```

* **Points clés :**
* **Filtre universel `{}` :** Un document filtre vide sélectionne l'intégralité des documents de la collection.
* **Projection négative (Exclusion) :** L'usage de `0` masque uniquement `extract` et `_id` tout en conservant tous les autres champs du document (`title`, `year`, `cast`, `genres`, etc.). Rappel : il est interdit de mélanger `1` et `0` dans une même projection, sauf pour `_id: 0` (Module 02, Section 4.1).



---

### Correction Exercice 5 : Tri multi-critères (`restaurants`)

```javascript
db.restaurants.find(
  {},
  { borough: 1, name: 1, cuisine: 1, _id: 0 }
)
.sort({ borough: 1, name: -1 })
.skip(10)
.limit(6)

```

* **Points clés :**
* **Hiérarchie des clés dans `.sort()` :** L'ordre des propriétés dans le document BSON détermine la priorité du tri. MongoDB classe d'abord tous les restaurants par `borough` croissant (`A` $\rightarrow$ `Z`), puis départage les restaurants d'un même quartier par `name` décroissant (`Z` $\rightarrow$ `A`).



---

## 5. Pour Aller Plus Loin (Pont vers le Support Officiel)

Une fois ces 5 exercices maîtrisés, vous êtes prêt à aborder :

1. **Le Module 04 (`04_TP2_PRATIQUE_OPERATEURS_ET_TABLEAUX.md`) :** Mise en pratique des opérateurs avancés (`$in`, `$regex`, `$exists`, `$all`, `$size`) et du piège de `$elemMatch` (Module 02, Sections 2 et 3).
2. **Les exercices officiels du support (`NoSQL ISB 2026-2027.pdf`) :**
* *TD 3 — Exercice TD 3.2a* (p. 49) : Requêtes avec tri et projection sur la collection `commandes`.
* *TP 1.2 — Exercice TP 1.4* (p. 60) : Chargement Python de 200 000 commandes (Programme TP 1.1) et écriture de requêtes CRUD complexes.