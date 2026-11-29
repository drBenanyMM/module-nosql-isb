# Guide d'installation et de prise en main — Environnement MongoDB (ISB)

Ce guide explique comment démarrer l'environnement de travail MongoDB, importer les jeux de données du cours (`etudiants.json`, `modules.json`, `professeurs.json`) et se connecter à la base de données **`isb`**.

## 1. Prérequis

* **Docker Desktop** installé et démarré sur votre machine (Windows, macOS ou Linux).
* Un terminal (terminal intégré de **VS Code**, Terminal macOS/Linux ou PowerShell).

## 2. Démarrage des conteneurs (MongoDB & Mongo Express)

1. Ouvrez votre terminal et placez-vous dans le dossier `00-environnement` du dépôt :
   ```bash
   cd module-nosql-isb/00-environnement
   ```

2. Lancez les services en arrière-plan avec Docker Compose :
   ```bash
   docker compose up -d
   ```
   Cette commande démarre deux conteneurs :
   * **`isb-mongodb`** : le serveur de base de données MongoDB 7 (port `27017`).
   * **`isb-mongo-express`** : l'interface web d'administration graphique (port `8081`).

3. Vérifiez que les conteneurs sont actifs :
   ```bash
   docker ps
   ```

## 3. Importation des données initiales (`isb`)

Les fichiers JSON situés dans `../data/isb` sont automatiquement montés dans le conteneur. Pour les importer dans la base `isb` :

### Sur macOS / Linux (ou Git Bash sous Windows)

Rendez le script exécutable puis lancez-le :
```bash
chmod +x import_data.sh
./import_data.sh
```

### Sous Windows (PowerShell)

Exécutez les commandes `mongoimport` directement :
```powershell
foreach ($col in "etudiants", "modules", "professeurs") {
    docker exec -i isb-mongodb mongoimport `
      --username admin `
      --password adminpassword `
      --authenticationDatabase admin `
      --db isb `
      --collection $col `
      --file "/data/isb/$col.json" `
      --jsonArray `
      --drop
}
```

## 4. Connexion et exploration de la base

### Option A : Via le shell interactif `mongosh` (Terminal)

Depuis le terminal de votre ordinateur (VS Code, Terminal, PowerShell), exécutez :
```bash
docker exec -it isb-mongodb mongosh -u admin -p adminpassword --authenticationDatabase admin
```

Une fois connecté (`test>`), sélectionnez la base `isb` et vérifiez les collections :
```javascript
use isb
show collections
db.etudiants.find()
```

> **Note concernant l'onglet *Exec* de Docker Desktop :**
> L'onglet *Exec* vous place directement à l'intérieur du conteneur Linux (`#`). Ne tapez pas `docker exec ...` à cet endroit ; lancez directement :
> ```bash
> mongosh -u admin -p adminpassword --authenticationDatabase admin
> ```

### Option B : Via l'interface web Mongo Express (Navigateur)

1. Ouvrez votre navigateur à l'adresse : [**http://localhost:8081**](http://localhost:8081)
2. Connectez-vous avec les identifiants suivants :
   * **Nom d'utilisateur :** `isb`
   * **Mot de passe :** `isb`
3. Cliquez sur la base **`isb`** pour explorer visuellement les collections `etudiants`, `modules` et `professeurs`.

## 5. Arrêt de l'environnement

À la fin de votre séance de TP, vous pouvez arrêter les conteneurs tout en conservant vos données :
```bash
docker compose stop
```
*(Pour les redémarrer à la séance suivante : `docker compose start`)*

Pour supprimer complètement les conteneurs et remettre la base à zéro :
```bash
docker compose down -v
```