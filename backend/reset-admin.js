require('dotenv').config();
const bcrypt = require('bcryptjs');
const { run, get, initDB } = require('./database/db');

async function resetAdmin() {
  await initDB();

  const email = 'admin@burkindiagro.bf';
  const password = 'admin123';
  const hash = bcrypt.hashSync(password, 10);
  const existing = await get('SELECT id FROM users WHERE email = ?', [email]);

  if (existing) {
    await run(
      'UPDATE users SET password_hash = ?, is_admin = 1, name = ? WHERE email = ?',
      [hash, 'Administrateur', email],
    );
    console.log('✅ Mot de passe admin réinitialisé.');
  } else {
    await run(
      'INSERT INTO users (id, name, email, password_hash, is_admin) VALUES (?, ?, ?, ?, ?)',
      ['admin-001', 'Administrateur', email, hash, 1],
    );
    console.log('✅ Compte admin créé.');
  }

  console.log(`   Email    : ${email}`);
  console.log(`   Mot de passe : ${password}`);
  process.exit(0);
}

resetAdmin().catch((err) => {
  console.error('Erreur:', err);
  process.exit(1);
});
