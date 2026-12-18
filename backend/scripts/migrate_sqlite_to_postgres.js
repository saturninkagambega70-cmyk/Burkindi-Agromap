/**
 * Migre les données de SQLite (local) vers Postgres (DATABASE_URL).
 * Usage:
 *   cd backend
 *   DATABASE_URL="postgres://..." node scripts/migrate_sqlite_to_postgres.js
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });
const sqlite3 = require('sqlite3').verbose();
const { Pool } = require('pg');
const path = require('path');

const sqlitePath = process.env.SQLITE_PATH || path.join(__dirname, '..', 'agromap.db');
const DATABASE_URL = process.env.DATABASE_URL;
if (!DATABASE_URL) {
  console.error('DATABASE_URL manquant');
  process.exit(1);
}

const db = new sqlite3.Database(sqlitePath);
const pool = new Pool({ connectionString: DATABASE_URL, ssl: process.env.PG_SSL === 'false' ? false : { rejectUnauthorized: false } });

function all(sql, params=[]) {
  return new Promise((resolve, reject) => db.all(sql, params, (e, rows) => e ? reject(e) : resolve(rows)));
}

const tables = [
  'users','opportunities','applications','bookmarks','payments','stats','notifications',
  'courses','lessons','quizzes','enrollments','lesson_progress','certificates',
  'paid_formations','paid_formation_videos','formation_purchases',
  'formation_chapters','formation_lessons','formation_lesson_questions','formation_lesson_progress','formation_certificates'
];

(async () => {
  for (const table of tables) {
    let rows;
    try { rows = await all(`SELECT * FROM ${table}`); } catch (e) { console.log('skip', table, e.message); continue; }
    if (!rows.length) { console.log('empty', table); continue; }
    const cols = Object.keys(rows[0]);
    const colList = cols.map(c => `"${c}"`).join(',');
    let inserted = 0;
    for (const row of rows) {
      const vals = cols.map(c => row[c]);
      const placeholders = cols.map((_,i)=>`$${i+1}`).join(',');
      try {
        await pool.query(`INSERT INTO ${table} (${colList}) VALUES (${placeholders}) ON CONFLICT DO NOTHING`, vals);
        inserted++;
      } catch (e) {
        console.error('err', table, row.id || '', e.message);
      }
    }
    console.log('migrated', table, inserted+'/'+rows.length);
  }
  await pool.end();
  db.close();
  console.log('done');
})().catch(e => { console.error(e); process.exit(1); });
