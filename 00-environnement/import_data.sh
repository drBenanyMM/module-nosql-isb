#!/usr/bin/env bash
set -e

CONTAINER_NAME="isb-mongodb"
DB_NAME="isb"
MONGO_USER="admin"
MONGO_PASS="adminpassword"

echo "Importation des données ISB dans MongoDB (base : $DB_NAME)..."

for collection in etudiants modules professeurs; do
  echo "-> Importation de ${collection}.json..."
  docker exec -i "$CONTAINER_NAME" mongoimport \
    --username "$MONGO_USER" \
    --password "$MONGO_PASS" \
    --authenticationDatabase admin \
    --db "$DB_NAME" \
    --collection "$collection" \
    --file "/data/isb/${collection}.json" \
    --jsonArray \
    --drop
done

echo "Importation terminée avec succès !"
