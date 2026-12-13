// ============================================================
// TP0 : PRISE EN MAIN MONGODB — BASE ISB
// Étudiant :
// ============================================================

// 1. Basculer sur la base de données ISB
use isb

// 2. Insérer 5 étudiants dans la collection Etudiants (déjà importés via import_data.sh, ou via insertMany)
// db.etudiants.insertMany([ ... ])

// 3. Insérer le professeur EL BENANY dans la collection Professeur
// db.professeurs.insertOne({ ... })

// 4. Insérer les 2 modules (NoSQL et Python) dans la collection Modules
// db.modules.insertMany([ ... ])

// 5. Afficher la liste des collections de la base ISB
show collections

// 6. Afficher le contenu de chaque collection
db.etudiants.find()
db.professeurs.find()
db.modules.find()

// 7. Compter le nombre d'étudiants
db.etudiants.countDocuments()

// 8. Afficher uniquement le nom et le prénom des étudiants (sans _id)
db.etudiants.find({}, { nom: 1, prenom: 1, _id: 0 })
