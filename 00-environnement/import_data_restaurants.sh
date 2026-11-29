#!/usr/bin/env bash
set -e

CONTAINER_NAME="isb-mongodb"
DB_NAME="isb"
MONGO_USER="admin"
MONGO_PASS="adminpassword"

# Résout le chemin du fichier restaurants.json par rapport au dossier du script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_FILE="$SCRIPT_DIR/../data/restaurants.json"

echo "Copie de restaurants.json dans le conteneur $CONTAINER_NAME..."
docker cp "$LOCAL_FILE" "$CONTAINER_NAME:/tmp/restaurants.json"

echo "Importation de restaurants.json dans MongoDB (base : $DB_NAME)..."
docker exec -i "$CONTAINER_NAME" mongoimport \
  --username "$MONGO_USER" \
  --password "$MONGO_PASS" \
  --authenticationDatabase admin \
  --db "$DB_NAME" \
  --collection restaurants \
  --file /tmp/restaurants.json \
  --drop

echo "Importation de restaurants terminée avec succès !"