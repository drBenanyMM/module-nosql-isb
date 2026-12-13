# Projet du Module : Une Application à Persistance NoSQL Polyglotte

**Établissement :** International School of Business (ISB) — Nouakchott  
**Formation :** Master 1 — Intelligence Artificielle  
**Module :** Bases de données NoSQL (39 h)  
**Enseignant responsable :** Dr. Mohamed Mahmoud EL BENANY  
**Séances encadrées :** Séances S22 et S23 (3 h encadrées + environ 20 h de travail personnel en binôme)  
**Pondération dans la note finale :** **30 %** (code, rapport et soutenance avec démonstration)  
**Référence au support officiel :** *Quatrième partie IV — Projet* (`Support_Cours_NoSQL_ISB_2026-2027.pdf`, pp. 69–70)

---

## 1. Objectifs Pédagogiques

À travers ce projet intégrateur, chaque binôme doit être capable de :
1. **Concevoir et justifier l'architecture de données** d'une application réaliste combinant au moins **deux systèmes NoSQL** (persistance polyglotte).
2. **Modéliser les données à partir des requêtes** (*Query-Driven Modeling* : documents BSON, tables CQL et clés de partition, graphe de propriétés, structures Redis ou index vectoriels).
3. **Déployer une infrastructure distribuée** via Docker Compose, incluant au moins une base répliquée, et démontrer sa résilience face à la panne d'un nœud.
4. **Mesurer et optimiser les performances** des requêtes critiques (avant et après indexation / modélisation).
5. **Discuter les compromis** de cohérence, de synchronisation entre systèmes (CDC, patron *Outbox*) et les limites de l'architecture proposée.

---

## 2. Organisation et Exigences Techniques

* **Constitution des groupes :** Binômes (trinômes autorisés uniquement à titre exceptionnel sur validation de l'enseignant).
* **Sujet libre ou proposé :** Les groupes peuvent choisir l'un des 6 sujets ci-dessous ou proposer un sujet original lors de la séance **S22**.

### Cahier des charges obligatoire (7 exigences)
Chaque projet doit impérativement :
1. **Décrire l'application**, ses profils d'utilisateurs et la **liste ordonnée des requêtes** qu'elle doit servir (*flux de l'application*).
2. **Utiliser au moins deux systèmes** parmi **Redis**, **MongoDB**, **Cassandra** et **Neo4j** (ou une base/extension vectorielle), chaque choix étant justifié par une requête ou une contrainte technique précise (théorèmes CAP / PACELC, latence, structure des données).
3. **Présenter le modèle de données complet** de chaque système retenu : structure des documents JSON/BSON, tables CQL avec justification des clés de partition et de regroupement, schéma de graphe (étiquettes, relations, propriétés), conventions de nommage des clés Redis, ainsi que tous les **index** créés.
4. **Charger un volume significatif de données** : au moins **un million d'éléments au total** (générés synthétiquement par script Python ou issus de jeux de données ouverts).
5. **Mesurer les performances** des requêtes principales (**latence médiane** et **$95^{\text{e}}$ centile — p95**), avant et après optimisation (appuyées par `.explain("executionStats")`, `TRACING ON` ou `PROFILE`).
6. **Déployer l'ensemble via `docker-compose.yml`**, avec au moins **une base répliquée** (par exemple un *Replica Set* MongoDB à 3 nœuds ou une grappe Cassandra), et **démontrer en direct le comportement lors de la panne d'un nœud** (basculement / *failover*, quorums).
7. **Discuter la cohérence, la synchronisation inter-systèmes et les limites** (éviter la double écriture non atomique ; privilégier une source de vérité unique et la capture des changements / CDC).

---

## 3. Sujets Proposés

| Code | Intitulé du projet | Architecture polyglotte suggérée |
| :--- | :--- | :--- |
| **P1** | **Place de marché en ligne** | **MongoDB** (catalogue produits hétérogène), **Redis** (paniers d'achat avec TTL et sessions), **Neo4j** (recommandations *« achetés ensemble »*). |
| **P2** | **Plateforme de suivi agricole et météorologique** | **Cassandra** (séries temporelles des capteurs par station et jour), **Redis Streams** (tableau de bord temps réel et alertes), **MongoDB** (métadonnées des parcelles et exploitants). |
| **P3** | **Réseau social universitaire** | **MongoDB** (profils et publications avec patron *Sous-ensemble*), **Redis** (fil d'actualité, compteurs de vues/likes), **Neo4j** (graphe d'amitié et suggestions d'amis communs). |
| **P4** | **Assistant documentaire (RAG)** | **MongoDB** (corpus de textes administratifs ou de cours en français et arabe découpés en passages), **Index / Base vectorielle** (plongements *embeddings* et recherche k-PPV), **Redis** (cache sémantique des réponses) + comparaison avec et sans pré-filtrage. |
| **P5** | **Détection de fraude à la carte de paiement** | **Cassandra** (historique massif des transactions par carte et période), **Neo4j** (graphe clients–marchands–appareils pour détecter les anneaux de fraude), **Redis** (règles de vélocité et compteurs en temps réel). |
| **P6** | **Gestion de flotte de transport** | **Cassandra** ou **Redis Géospatial** (positions GPS en flux continu), **MongoDB** (trajets, véhicules et réservations), **Neo4j** (réseau routier et calcul des plus courts chemins). |

---

## 4. Calendrier et Livrables

| Échéance | Livrable attendu | Format et contraintes |
| :--- | :--- | :--- |
| **Séance S22** | **Fiche de projet** | **1 page** : présentation de l'application, flux ordonné des requêtes, systèmes NoSQL retenus et stratégie de jeu de données. |
| **S22 + 2 semaines** | **Dépôt Git & Rapport** | Dépôt Git propre (`code`, `docker-compose.yml`, scripts de chargement et de benchmark, `README.md` reproductible) + **Rapport écrit de 10 pages maximum** (PDF). |
| **Séance S23** | **Soutenance orale** | **15 min de présentation** (incluant une démonstration en direct et un test de panne) + **5 min de questions**. |

---

## 5. Grille d'Évaluation (Barème sur 20 points)

| Critère d'évaluation | Barème |
| :--- | :---: |
| **Analyse du besoin et flux de requêtes** | **2 pts** |
| **Justification du choix des systèmes (CAP, PACELC, modèle)** | **3 pts** |
| **Qualité de la modélisation (clés, partitions, imbrication, index)** | **5 pts** |
| **Mise en œuvre technique et volume de données ($\ge 10^6$ éléments)** | **3 pts** |
| **Mesures de performance (médiane, p95) et optimisation** | **3 pts** |
| **Réplication, simulation de panne et analyse de cohérence** | **2 pts** |
| **Qualité du rapport (clarté, schémas d'architecture, limites)** | **1 pt** |
| **Soutenance et démonstration en direct** | **1 pt** |
| **Total** | **20 pts** |

> **Note importante sur l'individualisation des notes :** La répartition précise des tâches réalisées par chaque membre du groupe doit figurer en annexe du rapport. La note finale du projet peut être individualisée lors de l'entretien et des questions de soutenance.