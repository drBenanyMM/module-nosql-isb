# TD 03 : Modélisation Orientée Documents, Requêtes Avancées et Indexation MongoDB

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Séance :** TD 3 — Séance S10 (après le Chapitre 5 / Cours `CM05`)  
**Durée :** 1 h 30  
**Référence au support officiel :** *Travaux Dirigés 3 — Modélisation et requêtes MongoDB* (`Support_Cours_NoSQL_ISB_2026-2027.pdf`, pp. 49–50)

---

## Compétences Visées

À l'issue de cette séance de travaux dirigés, l'étudiant sera capable de :
1. **Choisir entre imbrication (*embedding*) et référence (*referencing*)** à partir des patrons d'accès et de la volumétrie des données (notamment le patron *Sous-ensemble*).
2. **Écrire des requêtes de lecture, de mise à jour atomique et des pipelines d'agrégation** sur des documents imbriqués et des tableaux (`$elemMatch`, `$addToSet`, `$unwind`, `$group`, `$map`, `$lookup`).
3. **Concevoir des index composés optimaux** en appliquant la **règle ESR** (*Equality, Sort, Range*) et interpréter les métriques d'un plan d'exécution `.explain("executionStats")`.

---

## Contexte des Données (Exercices 2 et 3)

Les exercices **TD 3.2** et **TD 3.3** portent sur deux collections :
1. **`commandes`** (cf. Chapitre 5, Programme 5.1, p. 21) :
   ```javascript
   {
     _id: 1001,
     date: ISODate("2026-11-02T10:15:00Z"),
     statut: "livrée", // Valeurs : "en cours", "expédiée", "livrée", "annulée"
     client: { id: 42, nom: "Aïcha Mint Sidi", ville: "Nouakchott" },
     lignes: [
       { produit: "the vert", qte: 2, prix: 350 },
       { produit: "sucre 5 kg", qte: 1, prix: 600 }
     ],
     tags: ["fidélité", "promo-novembre"]
   }
   ```
2. **`clients`** :
```javascript
{
  _id: 42,
  nom: "Aïcha Mint Sidi",
  ville: "Nouakchott",
  inscription: ISODate("2024-03-15T00:00:00Z")
}
```

---

## Exercice TD 3.1 — Imbriquer ou Référencer (Patron Sous-Ensemble)

### Énoncé

Une plateforme d'actualités publie des articles. Un article reçoit en moyenne **20 commentaires**, mais certains articles viraux en reçoivent **plus de 50 000**. La page principale d'un article affiche systématiquement les **10 commentaires les plus récents** ; un lien « Voir tous les commentaires » mène ensuite à la liste complète, paginée.

* **a)** Pourquoi imbriquer **tous** les commentaires dans le document de l'article est-il une mauvaise idée ?
* **b)** Pourquoi les stocker **tous** uniquement dans une collection séparée n'est-il pas optimal non plus ?
* **c)** Proposer une modélisation hybride optimale et les index associés.

### Éléments de Correction et Analyse

* **a) Limites de l'imbrication totale :** Un tableau qui croît sans limite constitue un anti-patron majeur (Propriété 5.1, p. 24) : il risque d'atteindre la **limite physique de 16 Mo** par document BSON, alourdit inutilement le transfert réseau à chaque lecture de l'article, et dégrade les performances d'écriture (réallocation du document sur disque et mise à jour des index à chaque nouveau commentaire).
* **b) Limites de la référence pure :** L'affichage de la page d'un article (requête la plus fréquente de l'application) exigerait systématiquement **deux requêtes** (ou une jointure `$lookup` coûteuse) : une première pour charger l'article, et une seconde pour récupérer et trier les 10 derniers commentaires.
* **c) Modélisation hybride — Le patron *Sous-ensemble* (*Subset Pattern*, Chap. 5.5.1, p. 24) :**
* **Collection `articles` :** On imbrique uniquement les **10 commentaires les plus récents** dans un tableau borné `derniers_commentaires` ainsi qu'un compteur `nb_commentaires`. Lors de l'ajout d'un commentaire, on met à jour ce cache de manière atomique via `$push` combiné à `$each`, `$sort` et `$slice: -10` (et `$inc: { nb_commentaires: 1 }`).
* **Collection `commentaires` :** On stocke l'intégralité des commentaires (`{ _id, article_id, auteur, texte, date }`) pour la consultation paginée complète.
* **Index indispensable :** `db.commentaires.createIndex({ article_id: 1, date: -1 })` (permet de filtrer par article et d'obtenir les commentaires déjà triés du plus récent au plus ancien sans tri en mémoire).

---

## Exercice TD 3.2 — Requêtes, Mises à Jour Atomiques et Agrégations

### Énoncé

Écrire en syntaxe `mongosh` les opérations suivantes :

* **a)** Les commandes du client `42`, de la plus récente à la plus ancienne, en affichant uniquement la `date` et le `statut`.
* **b)** Les commandes contenant au moins `3` unités de `"the vert"` dans **une même ligne**.
* **c)** Le passage au statut `"annulée"` de toutes les commandes `"en cours"` antérieures au 1ᵉʳ octobre 2026.
* **d)** L'ajout du tag `"vip"` à la commande `1001`, sans créer de doublon.
* **e)** Les **5 produits** générant le plus fort chiffre d'affaires.
* **f)** Le **panier moyen** (montant moyen d'une commande) par ville.
* **g)** La liste des commandes enrichie avec l'**année d'inscription** du client (issue de la collection `clients`).

### Correction Détaillée

```javascript
// a) Filtrage par notation par points + projection + tri décroissant
db.commandes.find(
  { "client.id": 42 },
  { date: 1, statut: 1, _id: 0 }
).sort({ date: -1 })

// b) Filtrage conjoint sur un même élément de tableau ($elemMatch obligatoire)
db.commandes.find({
  lignes: {
    $elemMatch: { produit: "the vert", qte: { $gte: 3 } }
  }
})

// c) Mise à jour en masse (updateMany)
db.commandes.updateMany(
  {
    statut: "en cours",
    date: { $lt: ISODate("2026-10-01T00:00:00Z") }
  },
  { $set: { statut: "annulée" } }
)

// d) Ajout dans un tableau sans doublon ($addToSet)
db.commandes.updateOne(
  { _id: 1001 },
  { $addToSet: { tags: "vip" } }
)

// e) Top 5 des produits par chiffre d'affaires ($unwind +$group + $sort +$limit)
db.commandes.aggregate([
  { $unwind: "$lignes" },
  {
    $group: {
      _id: "$lignes.produit",
      ca: { $sum: {$multiply: ["$lignes.qte", "$lignes.prix"] } }
    }
  },
  { $sort: { ca: -1 } }, {$limit: 5 }
])

// f) Panier moyen par ville (calcul du total PAR commande avant le $group)
db.commandes.aggregate([
  {
    $addFields: {
      montant: {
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
      panier_moyen: { $avg: "$montant" }
    }
  }
])

// g) Jointure inter-collections avec $lookup et extraction de l'année ($year)
db.commandes.aggregate([
  {
    $lookup: {
      from: "clients",
      localField: "client.id",
      foreignField: "_id",
      as: "c"
    }
  },
  { $unwind: "$c" },
  {
    $project: {
      date: 1,
      statut: 1,
      annee_inscription: { $year: "$c.inscription" }
    }
  }
])

```

> **Analyse des pièges classiques (Support officiel, p. 50) :**
> * **Piège en b) :** Écrire `{ "lignes.produit": "the vert", "lignes.qte": { $gte: 3 } }` sans `$elemMatch` est **faux** : cette requête sélectionnerait une commande contenant 1 unité de thé vert sur une première ligne et 5 unités de sucre sur une seconde ligne.
> * **Piège en f) :** Utiliser `$unwind: "$lignes"` suivi de `$avg` calculerait le prix moyen **d'une ligne de produit**, et non le montant moyen **d'une commande entière**. L'opérateur `$map` permet de sommer les lignes à l'intérieur de chaque document avant d'appliquer `$group`.
> 
> 

---

## Exercice TD 3.3 — Conception d'Index (Règle ESR) et Lecture de Plan

### Énoncé

Une application exécute très fréquemment deux requêtes sur la collection `commandes` :

* **Q1 :** `db.commandes.find({ statut: "livrée", "client.ville": "Kiffa" }).sort({ date: -1 })`
* **Q2 :** `db.commandes.find({ date: { $gte: d1, $lt: d2 } })`
* **a)** Proposer un index composé optimal pour **Q1** en appliquant la **règle ESR**.
* **b)** Cet index est-il utilisable pour accélérer **Q2** ? Que proposer ?
* **c)** L'exécution de `Q1.explain("executionStats")` sans index indique : `stage: "COLLSCAN"`, `totalDocsExamined: 120000`, `nReturned: 35`. Interpréter ces métriques et indiquer ce que l'on observera après création du bon index.

### Éléments de Correction

* **a) Index optimal pour Q1 (Règle ESR — *Equality, Sort, Range*) :**
* **E (Égalité) :** `statut` et `"client.ville"` (l'ordre entre les deux égalités importe peu, on place idéalement le champ le plus sélectif en premier).
* **S (Tri / *Sort*) :** `date: -1`.
* **R (Intervalle / *Range*) :** Aucun.
* **Index à créer :**
```javascript
db.commandes.createIndex({ statut: 1, "client.ville": 1, date: -1 })

```

* **b) Utilité pour Q2 :**
* **Non.** Un index B-arbre composé ne peut être utilisé que si la requête filtre sur un **préfixe gauche** de l'index (`statut`, ou `statut` + `"client.ville"`). Comme `date` est en troisième position, Q2 ne peut pas l'exploiter efficacement.
* **Solution :** Créer un second index dédié `db.commandes.createIndex({ date: 1 })`, tout en gardant à l'esprit le compromis lecture/écriture (chaque index supplémentaire ralentit les opérations d'insertion et de mise à jour).


* **c) Interprétation du plan d'exécution :**
* **Avant index (`COLLSCAN`) :** MongoDB a dû lire séquentiellement l'intégralité des **120 000 documents** de la collection pour n'en retenir que **35** (ratio d'inefficacité $\frac{120\,000}{35} \approx 3\,428$), puis effectuer une étape coûteuse de tri en mémoire (`SORT`).
* **Après index (`IXSCAN` + `FETCH`) :** MongoDB parcourt directement l'index B-arbre (`totalKeysExamined: 35`), ne charge que les **35 documents pertinents** (`totalDocsExamined: 35`, ratio optimal égal à **$1$**), et **l'étape `SORT` disparaît complètement** car les entrées de l'index sont déjà ordonnées selon `date: -1`.
