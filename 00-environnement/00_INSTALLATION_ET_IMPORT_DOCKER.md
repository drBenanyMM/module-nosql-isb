# Module 00 : Mise en Place de l'Environnement Docker & Importation des Données MongoDB

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Références au support officiel (`NoSQL ISB 2026-2027.pdf`) :**
* *Guide du cours — Environnement logiciel* (p. iv)
* *Chapitre 5 — Bases orientées documents : MongoDB* (Séances S8–S9, pp. 21–25)
* *Travaux Dirigés 3 — Modélisation et requêtes MongoDB* (Séance S10, pp. 49–50)
* *Travaux Pratiques 1.2 — MongoDB : chargement et requêtes* (Séance S11, pp. 60–61)
* *Annexe A.1 — Lancer les serveurs avec Docker* (p. 71)

---

## 1. Objectifs Pédagogiques de cette Fiche

Conformément à l'objectif d'apprentissage **n° 07** du module (*« déployer et interroger ces systèmes dans des conteneurs Docker et depuis Python »*, support p. iii), cette fiche vous guide pas à pas pour :
1. Déployer et vérifier l'instance **MongoDB 7** sous Docker (en cohérence avec l'Annexe A.1, p. 71).
2. Télécharger deux jeux de données réels au format JSON (`restaurants.json` et `movies.json`).
3. Transférer ces fichiers de votre machine hôte (macOS / Linux / Windows) vers le conteneur isolé `isb-mongodb`.
4. Charger les collections dans la base **`isb`** via l'utilitaire `mongoimport` en gérant l'authentification et les formats JSON.
5. Vérifier l'intégrité des données dans le shell interactif **`mongosh`** avant d'aborder le Chapitre 5 et le TP 1.

---

## 2. Prérequis Matériels et Logiciels

D'après la section *Environnement logiciel* du support de cours (p. iv) :
* **Matériel :** Un poste de travail disposant d'au moins **8 Go de mémoire vive (RAM)** (environ 4 Go libres pour les conteneurs).
* **Outils installés sur la machine hôte :**
  * **Docker** (ou Docker Desktop) opérationnel.
  * **Python 3.10+** avec le pilote `pymongo` (`pip install pymongo`, requis pour le TP 1.2, p. 60).
  * L'utilitaire en ligne de commande `curl` (inclus nativement sur macOS et Linux).

---

## 3. Lancement et Vérification de l'Environnement Docker

### 3.1 Architecture des conteneurs du TP
Dans votre environnement de travaux pratiques (`module-nosql-isb`), deux services principaux sont déployés via Docker (adapté de l'Annexe A.1, Programme A.1, p. 71) :
* **`isb-mongodb`** (image `mongo:7`, port `27017`) : le serveur de base de données orientée documents.
* **`isb-mongo-express`** (image `mongo-express:latest`, port `8081`) : l'interface web d'administration accessible via `http://localhost:8081`.

### 3.2 Vérifier l'état des conteneurs actifs
Ouvrez un **terminal système standard** (Terminal macOS, bash ou PowerShell) et exécutez :

```bash
docker ps

```

* **Validation attendue :** Les conteneurs `isb-mongodb` et `isb-mongo-express` doivent apparaître avec le statut `Up`.
* *Note : Si vous partez d'un environnement vierge sans `docker-compose.yml`, reportez-vous à l'Annexe A.1 (p. 71) du support de cours pour créer le réseau `nosql` et lancer le conteneur `mongo:7`.*

---

## 4. Téléchargement des Jeux de Données sur la Machine Hôte

> **Attention (Erreur fréquente) :** Les commandes `curl` et `docker` s'exécutent dans votre **terminal système**, et **non** à l'intérieur du shell `mongosh` (qui n'interprète que du JavaScript). Si vous êtes dans `mongosh` (`isb>`), tapez d'abord `exit`.

Placez-vous dans votre répertoire de travail (`00-environnement` ou `module-nosql-isb`) et téléchargez les deux jeux de données officiels :

```bash
# 1. Télécharger le jeu de données des restaurants de New York (format NDJSON)
curl -O [https://raw.githubusercontent.com/mongodb/docs-assets/primer-dataset/primer-dataset.json](https://raw.githubusercontent.com/mongodb/docs-assets/primer-dataset/primer-dataset.json)
mv primer-dataset.json restaurants.json

# 2. Télécharger le jeu de données cinématographique Wikipedia (format tableau JSON)
curl -O [https://raw.githubusercontent.com/prust/wikipedia-movie-data/master/movies.json](https://raw.githubusercontent.com/prust/wikipedia-movie-data/master/movies.json)

```

### Vérification du téléchargement

```bash
ls -lh restaurants.json movies.json

```

* **Validation attendue :** Les deux fichiers doivent être présents et non vides (environ **11 Mo** pour `restaurants.json` et **25 Mo** pour `movies.json`).

---

## 5. Transfert et Importation dans le Conteneur `isb-mongodb`

Un conteneur Docker dispose de son propre système de fichiers isolé. Pour que `mongoimport` puisse lire vos fichiers JSON, il faut d'abord les copier dans le répertoire `/tmp` du conteneur.

### 5.1 Copie des fichiers vers le conteneur

```bash
docker cp restaurants.json isb-mongodb:/tmp/restaurants.json
docker cp movies.json isb-mongodb:/tmp/movies.json

```

* **Validation attendue :** La commande se termine silencieusement sans message d'erreur.

### 5.2 Récupération des identifiants d'authentification

Lorsque le conteneur `mongo:7` est initialisé avec un compte administrateur (`MONGO_INITDB_ROOT_USERNAME`), toute opération d'importation nécessite une authentification auprès de la base système `admin`.

Exécutez cette commande pour afficher les identifiants configurés sur votre conteneur :

```bash
docker inspect isb-mongodb --format '{{range .Config.Env}}{{println .}}{{end}}' | grep MONGO_INITDB

```

Notez soigneusement les valeurs affichées pour `MONGO_INITDB_ROOT_USERNAME` (ex. `admin` ou `root`) et `MONGO_INITDB_ROOT_PASSWORD`.

### 5.3 Chargement des collections avec `mongoimport`

Exécutez les deux commandes suivantes en remplaçant `<USERNAME>` et `<PASSWORD>` par vos identifiants :

```bash
# Import 1 : Collection 'restaurants' dans la base 'isb'
docker exec -it isb-mongodb mongoimport \
  --username <USERNAME> \
  --password <PASSWORD> \
  --authenticationDatabase admin \
  --db isb --collection restaurants --file /tmp/restaurants.json

# Import 2 : Collection 'movies' dans la base 'isb' (avec --jsonArray)
docker exec -it isb-mongodb mongoimport \
  --username <USERNAME> \
  --password <PASSWORD> \
  --authenticationDatabase admin \
  --db isb --collection movies --file /tmp/movies.json --jsonArray

```

#### Pourquoi la syntaxe diffère-t-elle entre les deux fichiers ?

| Fichier source | Structure interne du JSON | Option `mongoimport` | Explication technique |
| --- | --- | --- | --- |
| `restaurants.json` | **NDJSON** (*Newline Delimited JSON* : un objet `{...}` par ligne) | *Aucune* | Format natif attendu par `mongoimport` par défaut. |
| `movies.json` | **Tableau JSON unique** `[ {...}, {...} ]` | `--jsonArray` | Indique à `mongoimport` d'extraire chaque élément du tableau racine comme un document distinct. |

> **Astuce en cas de ré-importation :** Si vous avez déjà importé ces fichiers et souhaitez éviter les doublons, ajoutez l'option `--drop` à la commande `mongoimport` pour vider la collection cible avant le chargement.

* **Validation attendue :** Chaque commande affiche en fin d'exécution :
`... document(s) imported successfully. 0 document(s) failed to import.`

---

## 6. Connexion au Shell `mongosh` et Validation des Données

Connectez-vous au client interactif `mongosh` (présenté au Chapitre 5, section 5.2, p. 22 et à l'Annexe A.1, p. 71) :

```bash
docker exec -it isb-mongodb mongosh -u <USERNAME> -p <PASSWORD> --authenticationDatabase admin

```

Une fois l'invite de commande MongoDB affichée, sélectionnez la base `isb` et contrôlez la volumétrie et la structure des documents importés :

```javascript
// 1. Basculer sur la base de travail 'isb'
use isb

// 2. Lister les collections disponibles
show collections

// 3. Compter le nombre de documents importés dans chaque collection
db.restaurants.countDocuments() // Attendu : 25 359 documents
db.movies.countDocuments()      // Attendu : > 36 000 documents

// 4. Inspecter la structure BSON d'un document de chaque collection
db.restaurants.findOne()
db.movies.findOne()

```

---

## 7. Dépannage Rapide (Erreurs Courantes)

| Message d'erreur rencontré | Cause probable | Solution |
| --- | --- | --- |
| `SyntaxError: Missing semicolon` lors d'un `curl` ou `docker` | Vous avez tapé une commande système à l'intérieur de `mongosh`. | Tapez `exit` pour revenir au terminal macOS/Linux, puis relancez la commande. |
| `error connecting to host: could not connect to server` | Le conteneur `isb-mongodb` est arrêté. | Vérifiez avec `docker ps -a` et démarrez-le via `docker start isb-mongodb`. |
| `Authentication failed` | Identifiants manquants ou mauvaise base d'authentification. | Vérifiez les variables via `docker inspect` (section 5.2) et ajoutez `--authenticationDatabase admin`. |
| `Failed: cannot decode array into a D` | Oubli de l'option `--jsonArray` lors de l'import de `movies.json`. | Ajoutez `--jsonArray` à la fin de la commande `mongoimport` pour `movies.json`. |

---

## 8. Suite du Parcours Pédagogique

Une fois votre base `isb` peuplée et validée :

1. **Module 01 (`01_PREREQUIS_INTERNES_CURSEURS_EXPLAIN.md`) :** Observation de l'anatomie BSON, du fonctionnement des curseurs (`FindCursor`), du *batching* et de l'analyse des plans d'exécution (`.explain("executionStats")`, cf. Chapitre 5.3, p. 22).
2. **Module 02 (`02_COURS_FIND_FILTRES_ET_PROJECTIONS.md`) :** Maîtrise théorique de `find()`, des opérateurs de filtrage, des structures imbriquées et des projections (cf. Chapitre 5.1–5.2, pp. 21–22).
3. **Travaux Pratiques (`03_TP1_PRATIQUE_FIND_TRI_PAGINATION.md` & TP 1 du support, pp. 59–61) :** Mise en pratique sur les collections `restaurants`, `movies` et `commandes`.
