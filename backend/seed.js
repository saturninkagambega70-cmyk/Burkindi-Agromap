require('dotenv').config();
const bcrypt = require('bcryptjs');
const { run, get, initDB } = require('./database/db');

async function seed() {
  console.log('🌱 Initialisation de la base...\n');

  await initDB();

  // Crée uniquement le compte administrateur s'il n'existe pas.
  // Aucune donnée fictive (utilisateurs, opportunités, paiements, etc.).
  const existingAdmin = await get(
    'SELECT id FROM users WHERE email = ?',
    ['admin@burkindiagro.bf'],
  );

  if (existingAdmin) {
    console.log('ℹ️  Admin déjà présent (admin@burkindiagro.bf)');
  } else {
    const adminId = 'admin-001';
    const adminHash = bcrypt.hashSync('admin123', 10);
    await run(
      'INSERT INTO users (id, name, email, password_hash, is_admin) VALUES (?, ?, ?, ?, ?)',
      [adminId, 'Administrateur', 'admin@burkindiagro.bf', adminHash, 1],
    );
    console.log('✅ Admin créé (admin@burkindiagro.bf / admin123)');
  }

  console.log('\n🎉 Base prête. Les utilisateurs et l\'admin peuvent maintenant créer le contenu.\n');
  process.exit(0);
}

seed().catch(err => {
  console.error('Seed error:', err);
  process.exit(1);
});
