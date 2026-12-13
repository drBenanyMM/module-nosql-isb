# CM 02 : Bases Orientées Documents (MongoDB) — Requêtes Avancées, Mises à Jour Atomiques, Pipeline d'Agrégation et Optimisation

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Positionnement dans le planning (`NoSQL ISB 2026-2027.pdf`) :**
* *Chapitre 5 — Bases orientées documents : MongoDB* (Séances S8 & S9, pp. 21–25)
* *Travaux Dirigés 3 — Modélisation et requêtes MongoDB* (Séance S10, pp. 49–50)
* *Travaux Pratiques 1.2 & 2.1–2.2 — Chargement, agrégation, index et plans d'exécution* (Séances S11 & S13, pp. 60–63)
* *Annexe A.2 — Aide-mémoire comparatif* (p. 72) & *Annexe B.3 — Sujet d'examen type* (p. 73)

**Jeux de données utilisés dans ce cours :**
* `isb.commandes` & `isb.clients` (collection de référence du Chapitre 5, Programme 5.1, p. 21, du TD 3 et des TP 1–2).
* `isb.etudiants`, `isb.modules`, `isb.professeurs` (collections de l'environnement `data/isb/` et du sujet d'examen Annexe B.3, p. 73).
* `isb.restaurants` & `isb.movies` (collections importées au Module 00).

---

## Objectifs Pédagogiques

À l'issue de ce chapitre (en cohérence avec les objectifs d'apprentissage **n° 05** et **n° 06** du module, p. iii), l'étudiant sera capable de :
1. **Formuler des requêtes de lecture complexes** (`find()`) sur des documents BSON imbriqués et des tableaux (`$elemMatch`, `$all`, `$in`, `$regex`, projections avancées).
2. **Exécuter des opérations d'écriture et de mise à jour atomiques** (`insertOne`, `updateOne`, `updateMany` avec `$set`, `$inc`, `$push`, `$addToSet`, pipelines de mise à jour, `deleteMany`).
3. **Concevoir des pipelines d'agrégation analytiques** (`$match`, `$unwind`, `$group`, `$project`, `$addFields`, `$sort`, `$limit`, `$lookup`, `$bucket`, `$facet`, `$merge`).
4. **Modéliser les données** (imbrication vs référence, patrons *Sous-ensemble*, *Seau*, *Référence étendue*) et garantir l'intégrité par **validation de schéma** (`$jsonSchema`).
5. **Optimiser les performances** grâce aux index B-arbres composés (**règle ESR**) et diagnostiquer les plans d'exécution avec `.explain("executionStats")`.

---

## 1. Le Modèle Document BSON et Rappel sur `find()`

### 1.1 Structure BSON et Principe de Modélisation
Dans MongoDB (Chapitre 5.1, p. 21), les données sont stockées sous forme de **documents BSON** (*Binary JSON*) regroupés en **collections**. Chaque document possède un identifiant unique `_id` (par défaut un `ObjectId` de 12 octets) et une taille maximale de **16 Mo**.

> **Principe fondamental de modélisation (Chapitre 5, p. 21) :**  
> *« Les données lues ensemble doivent être stockées ensemble. »*  
> *(Data that is accessed together should be stored together.)*

Exemple de document de référence de la collection `commandes` (Programme 5.1, p. 21) :
```javascript
{
  _id: ObjectId("6730f1c2a1b2c3d4e5f60718"),
  date: ISODate("2026-11-02T10:15:00Z"),
  statut: "livrée",
  client: { id: 42, nom: "Aïcha Mint Sidi", ville: "Nouakchott" },
  lignes: [
    { produit: "the vert", qte: 2, prix: 350 },
    { produit: "sucre 5 kg", qte: 1, prix: 600 }
  ],
  tags: ["fidélité", "promo-novembre"]
}

```

### 1.2 Synthèse des Requêtes `find(query, projection)`

Le moteur d'exécution de MongoDB applique toujours le pipeline logique suivant, quel que soit l'ordre de chaînage des méthodes dans `mongosh` :

$$\text{1. Filtrage } (\texttt{query}) \longrightarrow \text{2. Tri } (\texttt{sort}) \longrightarrow \text{3. Décalage } (\texttt{skip}) \longrightarrow \text{4. Limitation } (\texttt{limit}) \longrightarrow \text{5. Projection } (\texttt{projection})$$

#### Exemples complets sur `commandes` et `etudiants`

```javascript
// 1. Filtrage imbriqué + tri décroissant + pagination + projection positive (Programme 5.2, p. 22)
db.commandes.find(
  { statut: "livrée", "client.ville": "Nouakchott" },
  { date: 1, "client.nom": 1, _id: 0 }
)
.sort({ date: -1 })
.limit(10)

// 2. Opérateurs de plage ($gte), d'ensemble ($in) et filtrage conjoint sur tableau ($elemMatch)
// Rappel : $elemMatch impose qu'UNE MÊME ligne satisfasse produit == "the vert" ET qte >= 3 (TD 3.2b, p. 50)
db.commandes.find({
  date: { $gte: ISODate("2026-11-01T00:00:00Z") },
  statut: { $in: ["livrée", "expédiée"] },
  lignes: { $elemMatch: { produit: "the vert", qte: { $gte: 3 } } }
})

// 3. Astuce sur la taille minimale d'un tableau (au moins 4 lignes dans la commande — TP 1.4d, p. 60)
db.commandes.find({ "lignes.3": { $exists: true } })

// 4. Requête type examen (Annexe B.3a, p. 73) : étudiants de la filière "IA" avec au moins une note < 10
db.etudiants.find(
  { filiere: "IA", "notes.note": { $lt: 10 } },
  { nom: 1, filiere: 1, notes: 1, _id: 0 }
).sort({ nom: 1 })

```

---

## 2. Opérations d'Écriture et Mises à Jour Atomiques (CRUD)

*(Références : Chapitre 5.2, Programme 5.2, p. 22 ; TD 3.2c–d, p. 50 ; TP 1.4e–f, p. 60)*

### 2.1 Propriété d'Atomicité au Niveau du Document

Dans MongoDB, **toute opération d'écriture portant sur un seul document est strictement atomique**, même si elle modifie simultanément plusieurs champs scalaires, des sous-documents et des tableaux. C'est une justification majeure de l'imbrication : ce qui doit être modifié ensemble gagne à être stocké dans un même document.

### 2.2 Opérateurs de Mise à Jour Principaux

| Opérateur | Rôle | Exemple Syntaxique |
| --- | --- | --- |
| **`$set`** | Crée ou remplace la valeur d'un champ. | `{ $set: { statut: "expédiée" } }` |
| **`$unset`** | Supprime définitivement un champ du document. | `{ $unset: { code_promo: "" } }` |
| **`$inc`** | Incrémente (ou décrémente) atomiquement un nombre. | `{ $inc: { version: 1, qte: -2 } }` |
| **`$push`** | Ajoute un ou plusieurs éléments en fin de tableau. | `{ $push: { tags: "express" } }` |
| **`$addToSet`** | Ajoute un élément au tableau **uniquement s'il est absent** (ensemble). | `{ $addToSet: { tags: "vip" } }` |
| **`$pull`** | Retire d'un tableau tous les éléments vérifiant une condition. | `{ $pull: { tags: "brouillon" } }` |

### 2.3 Exemples Pratiques Complets

```javascript
// 1. Insertion d'un document (Programme 5.2, p. 22)
db.commandes.insertOne({
  _id: 1001,
  date: new Date(),
  statut: "en cours",
  client: { id: 7, nom: "Sidi Ould Ahmed", ville: "Atar" },
  lignes: [
    { produit: "the vert", qte: 2, prix: 350 }
  ],
  tags: ["nouveau-client"]
})

// 2. Mise à jour atomique combinant plusieurs opérateurs sur un même document
db.commandes.updateOne(
  { _id: 1001 },
  {
    $set: { statut: "expédiée" },
    $addToSet: { tags: "vip" },   // Évite les doublons dans le tableau tags (TD 3.2d, p. 50)
    $inc: { version: 1 }
  }
)

// 3. Upsert (mise à jour si le document existe, insertion automatique sinon)
db.stocks.updateOne(
  { produit: "the vert" },
  { $inc: { qte: -2 } },
  { upsert: true }
)

// 4. Mise à jour en masse (updateMany) : annuler les commandes "en cours" avant octobre 2026 (TD 3.2c)
db.commandes.updateMany(
  { statut: "en cours", date: { $lt: ISODate("2026-10-01T00:00:00Z") } },
  { $set: { statut: "annulée" } }
)

// 5. Mise à jour par pipeline d'agrégation : calculer et stocker le champ 'montant' sur chaque commande (TP 1.4e, p. 60)
db.commandes.updateMany(
  {},
  [
    {
      $set: {
        montant: {
          $sum: {$map: {
              input: "$lignes",
              as: "l",
              in: { $multiply: ["$$l.qte", "$$l.prix"] }
            }
          }
        }
      }
    }
  ]
)

// 6. Suppression conditionnelle (deleteMany — TP 1.4f, p. 60)
db.commandes.deleteMany({
  statut: "annulée",
  date: {
    $gte: ISODate("2026-01-01T00:00:00Z"),
    $lt: ISODate("2026-02-01T00:00:00Z")
  }
})

```

---

## 3. Le Pipeline d'Agrégation (`db.<collection>.aggregate([...])`)

*(Références : Chapitre 5.4, Table 5.1 & Programme 5.4, p. 23 ; TD 3.2e–g, p. 50 ; TP 2.1, p. 63)*

Le **pipeline d'agrégation** transforme un flux de documents à travers une séquence d'étapes (*stages*). La sortie de l'étape $i$ devient l'entrée de l'étape $i + 1$.

### 3.1 Panorama des Étapes Fondamentales

| Étape (*Stage*) | Rôle dans le Pipeline | Équivalent SQL |
| --- | --- | --- |
| **`$match`** | Filtre les documents entrants (utilise la syntaxe `find`). | `WHERE` / `HAVING` |
| **`$project`** | Sélectionne, renomme ou calcule de nouveaux champs (masque les autres). | `SELECT` |
| **`$addFields`** | Ajoute des champs calculés en conservant tous les champs existants. | `SELECT *, expr AS ...` |
| **`$unwind`** | Déplie un tableau de $N$ éléments en $N$ documents distincts. | `CROSS JOIN UNNEST` |
| **`$group`** | Regroupe par une clé `_id` et applique des accumulateurs (`$sum`, `$avg`, `$min`, `$max`, `$push`, `$addToSet`, `$first`). | `GROUP BY` |
| **`$sort`** | Trie le flux de documents (`1` ascendant, `-1` descendant). | `ORDER BY` |
| **`$limit` / `$skip**` | Plafonne ou décale le nombre de documents transmis. | `LIMIT` / `OFFSET` |
| **`$lookup`** | Effectue une jointure externe gauche avec une autre collection. | `LEFT OUTER JOIN` |
| **`$bucket`** | Regroupe les documents par intervalles numériques (histogrammes). | `CASE WHEN ... GROUP BY` |
| **`$facet`** | Exécute plusieurs sous-pipelines en parallèle sur le même flux. | Requêtes analytiques multiples |
| **`$merge` / `$out**` | Matérialise le résultat du pipeline dans une collection cible. | `CREATE MATERIALIZED VIEW` |

> **Règle d'or de performance (Chapitre 5.4, p. 23) :**
> Placez toujours **`$match`** (et `$project`) **le plus tôt possible** dans le pipeline : seules les premières étapes peuvent exploiter les index B-arbres de la collection, et chaque document éliminé dès l'entrée réduit la charge CPU et mémoire des étapes suivantes (`$unwind`, `$group`, `$sort`).

### 3.2 Exemples Complets et Progressifs

#### Exemple 1 : Chiffre d'affaires et nombre de commandes distinctes par ville (Programme 5.4, p. 23)

```javascript
db.commandes.aggregate([
  // Étape 1 : Filtrer tôt (exploite un index sur { statut: 1, date: 1 })
  {
    $match: {
      statut: "livrée",
      date: {
        $gte: ISODate("2026-11-01T00:00:00Z"),
        $lt: ISODate("2026-12-01T00:00:00Z")
      }
    }
  },
  // Étape 2 : Déplier le tableau 'lignes' pour accéder à chaque produit acheté
  { $unwind: "$lignes" },
  // Étape 3 : Regrouper par ville du client
  {
    $group: {
      _id: "$client.ville",
      ca: { $sum: {$multiply: ["$lignes.qte", "$lignes.prix"] } },
      commandes: { $addToSet: "$_id" } // Ensemble sans doublon des identifiants de commande
    }
  },
  // Étape 4 : Calculer la cardinalité de l'ensemble des commandes
  {
    $project: {
      _id: 0,
      ville: "$_id",
      ca: 1,
      nb_commandes: { $size: "$commandes" }
    }
  },
  // Étape 5 : Trier par chiffre d'affaires décroissant
  { $sort: { ca: -1 } }
])

```

#### Exemple 2 : Éviter le piège de la double agrégation — Panier moyen par ville (TD 3.2f, p. 50) & Moyenne des moyennes (Annexe B.3c, p. 73)

*Piège classique :* Si l'on fait `$unwind: "$lignes"` avant `$group` avec `$avg`, MongoDB calcule la moyenne **par ligne de produit** et non **par commande** ! Il faut d'abord calculer le total au niveau de chaque document avant de regrouper :

```javascript
// A. Panier moyen par ville (TD 3.2f, p. 50)
db.commandes.aggregate([
  { $match: { statut: "livrée" } },
  {
    $addFields: {
      montant_commande: {
        $sum: {$map: {
            input: "$lignes",
            as: "l",
            in: { $multiply: ["$$l.qte", "$$l.prix"] }
          }
        }
      }
    }
  },
  {
    $group: {
      _id: "$client.ville",
      panier_moyen: { $avg: "$montant_commande" },
      nb_commandes: { $sum: 1 } } }, {$sort: { panier_moyen: -1 } }
])

// B. Moyenne des moyennes des étudiants par filière (Sujet d'examen Annexe B.3c, p. 73)
db.etudiants.aggregate([
  {
    $project: {
      filiere: 1,
      moyenne_etudiant: { $avg: "$notes.note" } // Moyenne directe sur le tableau notes de chaque étudiant
    }
  },
  {
    $group: {
      _id: "$filiere",
      moyenne_generale_filiere: { $avg: "$moyenne_etudiant" },
      effectif: { $sum: 1 } } }, {$sort: { moyenne_generale_filiere: -1 } }
])

```

#### Exemple 3 : Jointure inter-collections avec `$lookup` (TD 3.2g, p. 50)

```javascript
// Enrichir chaque commande avec l'année d'inscription du client issue de la collection 'clients'
db.commandes.aggregate([
  {
    $lookup: {
      from: "clients",             // Collection cible à joindre
      localField: "client.id",     // Clé étrangère dans 'commandes'
      foreignField: "_id",         // Clé primaire dans 'clients'
      as: "info_client"            // Tableau résultat (0 ou 1 élément)
    }
  },
  { $unwind: "$info_client" },     // Transforme le tableau à 1 élément en objet (équivalent INNER JOIN)
  {
    $project: {
      _id: 1,
      date: 1,
      statut: 1,
      nom_client: "$info_client.nom",
      annee_inscription: { $year: "$info_client.inscription" }
    }
  },
  { $limit: 10 }
])

```

#### Exemple 4 : Double regroupement (`$group` successifs) — Produit le plus vendu par ville (TP 2.1b, p. 63)

```javascript
db.commandes.aggregate([
  { $match: { statut: "livrée" } },
  { $unwind: "$lignes" },
  // 1er regroupement : quantité totale vendue par couple (ville, produit)
  {
    $group: {
      _id: { ville: "$client.ville", produit: "$lignes.produit" },
      qte_totale: { $sum: "$lignes.qte" }
    }
  },
  // Tri décroissant par quantité pour placer le produit leader en tête de chaque ville
  { $sort: { "_id.ville": 1, qte_totale: -1 } },
  // 2e regroupement : ne conserver que le 1er élément ($first) pour chaque ville
  {
    $group: {
      _id: "$_id.ville",
      produit_phare: { $first: "$_id.produit" },
      quantite_vendue: { $first: "$qte_totale" }
    }
  },
  { $sort: { quantite_vendue: -1 } }
])

```

#### Exemple 5 : Histogrammes (`$bucket`), Tableau de bord multi-axes (`$facet`) et Matérialisation (`$merge`) (TP 2.1c, e, f, p. 63)

```javascript
// A. Répartition des commandes par tranche de montant avec $bucket
db.commandes.aggregate([
  {
    $bucket: {
      groupBy: "$montant",
      boundaries: [0, 1000, 3000, 6000],
      default: "6000_et_plus",
      output: {
        nb_commandes: { $sum: 1 },
        montant_moyen: { $avg: "$montant" }
      }
    }
  }
])

// B. Tableau de bord analytique en une seule passe avec $facet
db.commandes.aggregate([
  {
    $facet: {
      par_statut: [
        { $group: { _id: "$statut", total: { $sum: 1 } } }
      ],
      ca_par_ville: [
        { $match: { statut: "livrée" } },
        { $group: { _id: "$client.ville", ca: { $sum: "$montant" } } },
        { $sort: { ca: -1 } }
      ],
      top_3_produits: [
        { $unwind: "$lignes" },
        { $group: { _id: "$lignes.produit", qte: { $sum: "$lignes.qte" } } },
        { $sort: { qte: -1 } }, {$limit: 3 }
      ]
    }
  }
])

// C. Matérialisation du chiffre d'affaires mensuel dans une collection dédiée via $merge
db.commandes.aggregate([
  { $match: { statut: "livrée" } },
  {
    $group: {
      _id: { $dateToString: { format: "\%Y-\%m", date: "$date" } },
      ca_mensuel: { $sum: "$montant" },
      nb_commandes: { $sum: 1 }
    }
  },
  { $sort: { _id: 1 } }, {$merge: {
      into: "ca_mensuel",
      on: "_id",
      whenMatched: "replace",
      whenNotMatched: "insert"
    }
  }
])

```

---

## 4. Indexation (Règle ESR) et Diagnostic de Performance (`explain`)

*(Références : Chapitre 3.2, p. 13 ; Chapitre 5.3, Programme 5.3, p. 22 ; TD 3.3, p. 50 ; TP 2.2, p. 63)*

### 4.1 Typologie des Index B-Arbres dans MongoDB

Le moteur WiredTiger implémente les index sous forme de **B-arbres** (complexité de recherche $O(\log n)$) :

* **Index simple :** `{ statut: 1 }`
* **Index composé :** `{ statut: 1, "client.ville": 1, date: -1 }` (l'ordre des clés est déterminant ; tout préfixe gauche de l'index est également utilisable).
* **Index Multikey :** Créé automatiquement dès qu'un champ indexé contient un tableau (ex. `db.commandes.createIndex({ "lignes.produit": 1 })` — une entrée d'index est générée par élément du tableau).
* **Index Unique :** `{ email: 1 }, { unique: true }`
* **Index TTL (*Time-To-Live*) :** Suppression automatique des documents expirés en tâche de fond (ex. `db.sessions.createIndex({ derniere_activite: 1 }, { expireAfterSeconds: 3600 })`, Programme 5.3, p. 22).

### 4.2 La Règle ESR (*Equality, Sort, Range*)

Pour concevoir un index composé optimal servant une requête combinant filtrage et tri, ordonnez les clés selon l'acronyme **ESR** :

1. **E (Equality) :** Les champs filtrés par égalité stricte (`=`, `$eq`) en premier.
2. **S (Sort) :** Les champs utilisés dans `.sort()` en deuxième position (évite un tri en mémoire `SORT` limité à 100 Mo).
3. **R (Range) :** Les champs filtrés par intervalle (`$gt`, `$lt`, `$in`, `$regex`) en dernière position.

#### Application concrète (TD 3.3a, p. 50 & TP 2.2b, p. 63)

Pour optimiser la requête fréquente :

```javascript
db.commandes.find({ statut: "livrée", "client.ville": "Kiffa" }).sort({ date: -1 })

```

* Égalités (**E**) : `statut`, `"client.ville"`
* Tri (**S**) : `date: -1`
* Index optimal : `db.commandes.createIndex({ statut: 1, "client.ville": 1, date: -1 })`

### 4.3 Lecture d'un Plan d'Exécution (`.explain("executionStats")`)

```javascript
db.commandes
  .find({ statut: "livrée", "client.ville": "Kiffa" })
  .sort({ date: -1 })
  .explain("executionStats")

```

| Indicateur `.explain()` | Plan Non Optimisé (Mauvais) | Plan Optimisé (Cible) |
| --- | --- | --- |
| **`winningPlan.stage`** | `COLLSCAN` + étape `SORT` en mémoire | `IXSCAN` $\rightarrow$ `FETCH` (ou `PROJECTION_COVERED`) |
| **`totalKeysExamined`** | `0` | Proche de `nReturned` |
| **`totalDocsExamined`** | Égal à la taille totale de la collection | Proche de `nReturned` (ratio $\approx 1$) |
| **`executionTimeMillis`** | Élevé (croît linéairement $O(n)$) | Quasi instantané ($O(\log n)$) |

> **Compromis Lecture / Écriture (Chapitre 3.1, p. 13 & TP 2.2c, p. 63) :**
> Chaque index accélère les lectures mais **ralentit les insertions, mises à jour et suppressions**, car MongoDB doit mettre à jour chaque B-arbre impacté lors de toute écriture. Ne créez que les index réellement utilisés par les requêtes critiques de l'application.

---

## 5. Modélisation des Données et Validation de Schéma (`$jsonSchema`)

*(Références : Chapitre 5.5–5.6, Table 5.2 & Programme 5.5, pp. 23–24 ; TD 3.1, p. 49 ; TP 1.5, p. 60)*

### 5.1 Imbrication (*Embedding*) vs Référence (*Referencing*)

| Critère | Imbriquer dans le document parent | Référencer dans une collection séparée |
| --- | --- | --- |
| **Patron d'accès** | Données toujours lues et modifiées ensemble. | Données lues indépendamment ou à des fréquences différentes. |
| **Cardinalité** | Relation *1-à-1* ou *1-à-quelques-uns* (taille bornée). | Relation *1-à-beaucoup* (non bornée) ou *plusieurs-à-plusieurs*. |
| **Volatilité** | Données imbriquées stables (ou cliché historique, ex. adresse de livraison). | Données partagées et fréquemment mises à jour (ex. profil client global). |
| **Risque limite 16 Mo** | Nul car le tableau est borné. | Évite l'anti-patron du tableau croissant à l'infini (Propriété 5.1, p. 24). |

### 5.2 Patrons de Conception Documentaires (Chapitre 5.5.1, pp. 23–24)

1. **Sous-ensemble (*Subset Pattern*, TD 3.1c, p. 49) :** Conserver les 10 commentaires ou avis les plus récents imbriqués dans le document principal (via `$push` + `$sort` + `$slice: -10`) et stocker l'historique complet dans une collection séparée.
2. **Référence étendue (*Extended Reference*) :** Stocker l'identifiant du client (`client.id`) accompagné uniquement des champs très fréquemment affichés (`nom`, `ville`).
3. **Seau (*Bucket Pattern*) :** Regrouper les mesures IoT d'un capteur par heure dans un seul document plutôt que d'insérer un document par seconde.
4. **Valeur calculée (*Computed Pattern*) :** Précalculer et stocker `montant` ou `moyenne` lors de l'écriture pour éviter les agrégations répétitives à la lecture.

### 5.3 Validation de Schéma par `$jsonSchema` (Programme 5.5, p. 24 & TP 1.5, p. 60)

Bien que MongoDB soit *schemaless* par défaut, il permet d'imposer un contrat de structure au niveau d'une collection lors des insertions et mises à jour :

```javascript
// Création d'une collection avec validateur JSON Schema (Programme 5.5, p. 24)
db.createCollection("clients", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["nom", "ville"],
      properties: {
        nom: { bsonType: "string", description: "Nom obligatoire (chaîne UTF-8)" },
        ville: {
          enum: ["Nouakchott", "Nouadhibou", "Atar", "Kiffa", "Rosso"],
          description: "Ville autorisée uniquement"
        },
        age: { bsonType: "int", minimum: 18 }
      }
    }
  }
})

// Ajout ou modification d'un validateur sur une collection existante via collMod (TP 1.5, p. 60)
db.runCommand({
  collMod: "commandes",
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["date", "statut", "lignes"],
      properties: {
        date: { bsonType: "date" },
        statut: { enum: ["en cours", "expédiée", "livrée", "annulée"] },
        lignes: {
          bsonType: "array",
          minItems: 1
        }
      }
    }
  },
  validationLevel: "strict" // Appliqué aux nouvelles insertions et mises à jour
})

```

*Note importante (TP 1.5, p. 61) :* L'ajout d'un validateur via `collMod` ne supprime ni ne modifie les documents invalides déjà présents dans la collection ; il bloque uniquement les futures opérations d'écriture non conformes.

---

## 6. Aide-Mémoire Comparatif : SQL vs MongoDB

*(Référence : Annexe A.2, Table A.1, p. 72)*

| Opération | SQL Relationnel | MongoDB (`mongosh`) |
| --- | --- | --- |
| **Insertion** | `INSERT INTO t (...) VALUES (...)` | `db.t.insertOne({...})` / `insertMany([...])` |
| **Lecture & Projection** | `SELECT a, b FROM t WHERE x = 1` | `db.t.find({ x: 1 }, { a: 1, b: 1, _id: 0 })` |
| **Mise à jour** | `UPDATE t SET a = 2 WHERE x = 1` | `db.t.updateMany({ x: 1 }, { $set: { a: 2 } })` |
| **Suppression** | `DELETE FROM t WHERE x = 1` | `db.t.deleteMany({ x: 1 })` |
| **Agrégation** | `SELECT k, COUNT(*) FROM t GROUP BY k` | `db.t.aggregate([{ $group: { _id: "$k", n: { $sum: 1 } } }])` |
| **Jointure** | `SELECT * FROM a LEFT JOIN b ON a.id = b.aid` | `db.a.aggregate([{ $lookup: { from: "b", localField: "id", foreignField: "aid", as: "b" } }])` |
| **Création d'index** | `CREATE INDEX idx ON t (a ASC, b DESC)` | `db.t.createIndex({ a: 1, b: -1 })` |
| **Plan d'exécution** | `EXPLAIN ANALYZE SELECT ...` | `db.t.find(...).explain("executionStats")` |