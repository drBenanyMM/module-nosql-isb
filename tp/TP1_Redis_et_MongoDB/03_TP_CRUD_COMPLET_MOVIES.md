# TP3 : Maîtriser 100 % du CRUD sur MongoDB avec `movies.json`

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Niveau :** Progressif (Facile · Intermédiaire · Difficile)  
**Durée estimée :** 2 h 30 à 3 h  
**Base & Collection :** `isb.movies`

---

## 1. Infrastructure Docker Utilisée

Ce TP repose exactement sur la configuration **`00-environnement/docker-compose.yml`** :

* **Serveur MongoDB (`isb-mongodb`) :** `mongo:7`, port `27017:27017`
  * Utilisateur root : `admin`
  * Mot de passe : `adminpassword`
  * Base initiale : `isb`
  * Volume de données : `../data` monté en lecture seule dans `/data/import:ro`
* **Interface Web (`isb-mongo-express`) :** `mongo-express:latest`, port `8081:8081`
  * URL : `http://localhost:8081`
  * Identifiants d'accès web : utilisateur `isb` / mot de passe `isb`
* **Réseau interne :** `isb-network` (bridge)

---

## 2. Démarrage de l'Environnement et Importation de `movies.json`

Depuis la racine du dépôt `module-nosql-isb/` :

### Étape 2.1 — Télécharger `movies.json` dans `data/`
*(Le dossier `data/` est déjà monté dans le conteneur sous `/data/import`.)*

```bash
# Avec wget
wget -O data/movies.json https://raw.githubusercontent.com/prust/wikipedia-movie-data/master/movies.json

# OU avec curl (si wget n'est pas installé sur macOS)
curl -L -o data/movies.json https://raw.githubusercontent.com/prust/wikipedia-movie-data/master/movies.json

# Vérifier le fichier téléchargé (~25 Mo)
ls -lh data/movies.json
```

### Étape 2.2 — Démarrer MongoDB et Mongo-Express
```bash
docker compose -f 00-environnement/docker-compose.yml up -d
docker compose -f 00-environnement/docker-compose.yml ps
```

### Étape 2.3 — Importer `movies.json` depuis le volume monté `/data/import`
Grâce au volume `- ../data:/data/import:ro` de votre `docker-compose.yml`, vous pouvez importer directement depuis le conteneur :

```bash
docker exec isb-mongodb mongoimport \
  --username admin \
  --password adminpassword \
  --authenticationDatabase admin \
  --db isb \
  --collection movies \
  --drop \
  --jsonArray \
  --file /data/import/movies.json
```

### Étape 2.4 — Se connecter avec `mongosh` et vérifier
```bash
docker exec -it isb-mongodb mongosh \
  -u admin \
  -p adminpassword \
  --authenticationDatabase admin \
  isb
```

Dans `mongosh` :
```javascript
show collections
db.movies.countDocuments()   // Attendu : > 36 000 documents
db.movies.findOne()          // Observer la structure exacte d'un film
```

Vous pouvez également vérifier visuellement la collection dans **Mongo-Express** : `http://localhost:8081` (identifiants : `isb` / `isb`).

---

## 3. Consignes de Travail

* Rédigez vos requêtes dans un fichier `.js` personnel placé dans **`mes_reponses/tp3_movies.js`** (dossier ignoré par Git).
* Pour chaque exercice : prédisez le résultat, exécutez la requête dans `mongosh`, notez le nombre de documents trouvés/modifiés (`matchedCount`, `modifiedCount`, `deletedCount`) et justifiez brièvement.
* *(Optionnel)* Pour travailler sur une copie de secours avant les exercices de modification/suppression :
  ```javascript
  db.movies.aggregate([{ $out: "movies_backup" }])
  ```

---

## Niveau 1 : Facile (Les Fondamentaux du CRUD)

### Exercice 1.1 — Create (`insertOne`)
Insérer un nouveau film mauritanien fictif dans `isb.movies` avec les champs suivants :
* `title`: `"Les Dunes de l'IA"`
* `year`: `2026`
* `cast`: `["Aïcha Mint Sidi", "Mohamed Ould Ali"]`
* `genres`: `["Sci-Fi", "Drama"]`
* `extract`: `"Un film sur des chercheurs en IA à Nouakchott."`

### Exercice 1.2 — Create (`insertMany` et doublon `_id`)
1. Insérer en une seule commande **3 films** fictifs de **2026** (chacun avec `title`, `year`, `cast`, `genres`).
2. Insérer un document avec un `_id` personnalisé : `"film-test-01"`, puis tenter de le réinsérer une seconde fois. **Relever et expliquer** l'erreur retournée par MongoDB.

### Exercice 1.3 — Read (`find`, projection, tri, pagination)
1. Trouver le film intitulé exactement `"The Matrix"` (afficher uniquement `title`, `year`, `genres`, sans `_id`).
2. Compter le nombre total de films sortis en **2018**.
3. Afficher les **5 films les plus récents** du genre `"Comedy"`, triés par `year` décroissant puis `title` croissant (`title`, `year`, `genres` sans `_id`).
4. Afficher la **page 3** des films de **2020** (à raison de **5 films par page**, triés par `title` croissant).

### Exercice 1.4 — Update (`updateOne` & `$set`)
Mettre à jour `"Les Dunes de l'IA"` pour :
1. Remplacer `extract` par `"Un thriller technologique tourné entre Nouakchott et Atar."`
2. Ajouter un champ numérique `rating: 8.5`.

### Exercice 1.5 — Update (`$inc` & `$unset`)
1. Augmenter de `0.5` la note (`rating`) de `"Les Dunes de l'IA"`.
2. Ajouter un champ temporaire `brouillon: true`, puis le supprimer définitivement avec `$unset`.

### Exercice 1.6 — Delete (`deleteOne` & `findOneAndDelete`)
1. Supprimer le document portant `_id: "film-test-01"`.
2. Supprimer `"Les Dunes de l'IA"` avec `findOneAndDelete()` afin d'afficher le document supprimé.

---

## Niveau 2 : Intermédiaire (Opérateurs Avancés & Tableaux)

### Exercice 2.1 — Read avec opérateurs de comparaison, d'ensemble et `$regex`
1. Afficher 5 films sortis entre **1995 et 2000** inclus, dont le genre **est** dans `["Action", "Thriller"]` mais **pas** dans `["Horror", "Comedy"]`.
2. Afficher les **5 premiers films** dont le titre contient `"Star"` (insensible à la casse).
3. Compter le nombre de films qui **possèdent** un champ `thumbnail` **non nul**.

### Exercice 2.2 — Read sur les tableaux (`$all`, `$size`, `$exists`)
1. Afficher les **5 premiers films** appartenant **simultanément** aux genres `"Action"`, `"Adventure"` et `"Sci-Fi"`.
2. Afficher les **5 premiers films** de **2019** ayant **exactement 3 acteurs** dans `cast`.
3. Compter le nombre de films de **2019** ayant **au moins 5 acteurs** dans `cast` (sans utiliser `$expr`).

### Exercice 2.3 — Projection avancée (`$slice`)
Afficher le titre (`title`) et **uniquement les 2 premiers acteurs** du tableau `cast` (sans `_id`) pour les **5 premiers films** sortis en **2021**.

### Exercice 2.4 — Update sur tableaux (`$push`, `$addToSet`, `$pull`, `$pop`)
Insérer d'abord ce document de test :
```javascript
db.movies.insertOne({
  _id: "test-tableaux",
  title: "Atelier MongoDB",
  year: 2026,
  cast: ["Alice", "Bob"],
  genres: ["Documentary"],
  notes: [12, 15, 18]
})
```
Effectuer les opérations successives :
1. Ajouter `"Charlie"` dans `cast` avec `$push`.
2. Tenter d'ajouter `"Alice"` dans `cast` **sans doublon** via `$addToSet`.
3. Ajouter **en une seule opération** `"David"` et `"Eve"` dans `cast` (`$push` + `$each`).
4. Retirer `"Bob"` du tableau `cast` avec `$pull`.
5. Retirer le **dernier élément** du tableau `notes` avec `$pop`.

### Exercice 2.5 — Update multiple & `upsert`
1. Utiliser `updateMany()` pour ajouter `archive: true` à tous les films sortis **avant 1920**.
2. Utiliser `updateOne()` avec **`{ upsert: true }`** pour mettre à jour (ou créer) le film `"Nouakchott Code"` en `2026` avec `$inc: { views: 1 }` et `$setOnInsert: { genres: ["Tech"] }`. **Réexécuter** la requête une seconde fois et comparer le résultat.

---

## Niveau 3 : Difficile (Opérateurs Positionnels, Pipelines & Atomicité)

### Exercice 3.1 — Mise à jour atomique triée et bornée (`$push` + `$each` + `$sort` + `$slice`)
Sur `_id: "test-tableaux"`, ajouter les scores `[19, 10, 14]` dans `notes`, **trier** le tableau par ordre décroissant et ne **conserver que les 3 meilleures notes** en une seule requête atomique.

### Exercice 3.2 — Mises à jour positionnelles (`$`, `$[]`, `arrayFilters`)
Insérer ce document enrichi :
```javascript
db.movies.insertOne({
  _id: "test-critiques",
  title: "Le Dernier Algorithme",
  year: 2026,
  critiques: [
    { source: "ISB Review", note: 14, valide: false },
    { source: "TechMag", note: 18, valide: false },
    { source: "CineIA", note: 9, valide: false }
  ]
})
```
1. **(`$`)** Passer `valide: true` uniquement sur la critique dont la `source` est `"TechMag"`.
2. **(`$[]`)** Ajouter `1` point (`$inc`) à **toutes** les notes du tableau `critiques`.
3. **(`$[<elem>]` + `arrayFilters`)** Ajouter `mention: "Excellent"` uniquement sur les critiques dont la note est **supérieure ou égale à 15**.

### Exercice 3.3 — `replaceOne()` vs `updateOne()`
1. Utiliser `replaceOne()` sur `_id: "test-critiques"` pour remplacer entièrement le document par `{ title: "Le Dernier Algorithme (Remaster)", year: 2027, version: 2 }`.
2. Vérifier avec `findOne({ _id: "test-critiques" })` ce qu'il est advenu du tableau `critiques` et **expliquer** la différence avec `updateOne(..., { $set: ... })`.

### Exercice 3.4 — Pipeline de mise à jour (`updateMany` avec `[ ... ]`)
En une seule commande `updateMany` utilisant un **pipeline d'agrégation** :
* Ajouter un champ `decennie` (ex. `2010` pour `2018`, `1990` pour `1994`) calculé à partir de `$year`.
* Ajouter un champ `nb_acteurs` égal à la taille du tableau `$cast` (`$size`, en gérant le cas absent via `$ifNull`).
* Ajouter un champ `categorie_cast` : `"Solo/Duo"` si `nb_acteurs <= 2`, `"Moyen"` si `<= 5`, `"Large"` sinon (`$switch`).

### Exercice 3.5 — `insertMany` non ordonné (`{ ordered: false }`)
Tenter d'insérer un lot de 3 documents où le **2ᵉ** possède un `_id` déjà existant (`"test-critiques"`), avec l'option **`{ ordered: false }`**. Vérifier que le **1ᵉʳ** et le **3ᵉ** document ont bien été insérés malgré l'erreur sur le 2ᵉ.

### Exercice 3.6 — Nettoyage sécurisé
1. Compter combien de films ont le champ `archive: true` (`year < 1920`).
2. Supprimer tous les documents de test créés durant ce TP (`_id` commençant par `"test-"` ou titres ajoutés aux exercices précédents).
3. Supprimer les champs ajoutés sur la collection d'origine (`archive`, `decennie`, `nb_acteurs`, `categorie_cast`) via `updateMany({}, { $unset: ... })`.