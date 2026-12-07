const sqlite3 = require('sqlite3').verbose();
const path = require('path');
const bcrypt = require('bcryptjs');

const dbPath = process.env.DB_PATH || path.join(__dirname, '..', 'agromap.db');
const db = new sqlite3.Database(dbPath);

// Enable WAL mode and foreign keys
db.run('PRAGMA journal_mode = WAL');
db.run('PRAGMA foreign_keys = ON');

// Promisify helpers
function run(sql, params = []) {
  return new Promise((resolve, reject) => {
    db.run(sql, params, function(err) {
      if (err) reject(err);
      else resolve({ lastID: this.lastID, changes: this.changes });
    });
  });
}

function get(sql, params = []) {
  return new Promise((resolve, reject) => {
    db.get(sql, params, (err, row) => {
      if (err) reject(err);
      else resolve(row);
    });
  });
}

function all(sql, params = []) {
  return new Promise((resolve, reject) => {
    db.all(sql, params, (err, rows) => {
      if (err) reject(err);
      else resolve(rows);
    });
  });
}

// Initialize tables
async function initDB() {
  await new Promise((resolve, reject) => {
    const schema = `
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        phone TEXT,
        location TEXT,
        password_hash TEXT NOT NULL,
        is_admin INTEGER DEFAULT 0,
        avatar_url TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS opportunities (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        location TEXT NOT NULL,
        organization TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('emploi', 'formation', 'materiel', 'marche')),
        salary TEXT,
        price REAL,
        material_mode TEXT DEFAULT 'both',
        quantity INTEGER DEFAULT 1,
        requirements TEXT,
        skills TEXT,
        icon TEXT DEFAULT '💼',
        latitude REAL,
        longitude REAL,
        image_url TEXT,
        image_urls TEXT,
        video_url TEXT,
        pdf_url TEXT,
        ppt_url TEXT,
        google_form_url TEXT,
        phone_number TEXT,
        whatsapp_number TEXT,
        status TEXT DEFAULT 'approved',
        created_by TEXT REFERENCES users(id),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS applications (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        user_name TEXT NOT NULL,
        user_email TEXT NOT NULL,
        opportunity_id TEXT NOT NULL REFERENCES opportunities(id),
        opportunity_title TEXT NOT NULL,
        status TEXT DEFAULT 'pending' CHECK(status IN ('pending', 'approved', 'rejected')),
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS bookmarks (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        opportunity_id TEXT NOT NULL REFERENCES opportunities(id),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(user_id, opportunity_id)
      );

      CREATE TABLE IF NOT EXISTS payments (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        user_name TEXT NOT NULL,
        opportunity_id TEXT NOT NULL REFERENCES opportunities(id),
        opportunity_title TEXT NOT NULL,
        amount REAL NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        method TEXT NOT NULL CHECK(method IN ('orange_money', 'moov_money', 'wave', 'card')),
        mode TEXT,
        status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'processing', 'completed', 'failed')),
        reference TEXT NOT NULL UNIQUE,
        provider_reference TEXT,
        checkout_url TEXT,
        phone TEXT,
        stock_decremented INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS stats (
        key TEXT PRIMARY KEY,
        value INTEGER DEFAULT 0
      );

      -- Notifications internes envoyées aux utilisateurs (candidatures, formations, certificats)
      CREATE TABLE IF NOT EXISTS notifications (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'info' CHECK(type IN ('application', 'formation', 'certificate', 'info')),
        data TEXT,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      -- Formations définies par l'administrateur
      CREATE TABLE IF NOT EXISTS courses (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT,
        icon TEXT DEFAULT '📚',
        created_by TEXT REFERENCES users(id),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS lessons (
        id TEXT PRIMARY KEY,
        course_id TEXT NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS quizzes (
        id TEXT PRIMARY KEY,
        lesson_id TEXT NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
        question TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        order_index INTEGER NOT NULL DEFAULT 0
      );

      -- Inscription d'un utilisateur à une formation
      CREATE TABLE IF NOT EXISTS enrollments (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        course_id TEXT NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        status TEXT NOT NULL DEFAULT 'enrolled' CHECK(status IN ('enrolled', 'completed')),
        enrolled_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        completed_at DATETIME,
        UNIQUE(user_id, course_id)
      );

      -- Progression leçon par leçon (résultat du quiz)
      CREATE TABLE IF NOT EXISTS lesson_progress (
        id TEXT PRIMARY KEY,
        enrollment_id TEXT NOT NULL REFERENCES enrollments(id) ON DELETE CASCADE,
        lesson_id TEXT NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
        score INTEGER NOT NULL DEFAULT 0,
        total INTEGER NOT NULL DEFAULT 0,
        passed INTEGER NOT NULL DEFAULT 0,
        completed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(enrollment_id, lesson_id)
      );

      CREATE TABLE IF NOT EXISTS certificates (
        id TEXT PRIMARY KEY,
        enrollment_id TEXT NOT NULL UNIQUE REFERENCES enrollments(id) ON DELETE CASCADE,
        user_id TEXT NOT NULL REFERENCES users(id),
        course_id TEXT NOT NULL REFERENCES courses(id),
        certificate_number TEXT NOT NULL UNIQUE,
        issued_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      -- Formations premium : contenu PDF ou vidéo vendu séparément des cours.
      CREATE TABLE IF NOT EXISTS paid_formations (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        cover_image_url TEXT,
        format TEXT NOT NULL CHECK(format IN ('pdf', 'video')),
        pdf_summary TEXT,
        pdf_url TEXT,
        pdf_price REAL,
        video_price REAL,
        created_by TEXT REFERENCES users(id),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS paid_formation_videos (
        id TEXT PRIMARY KEY,
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        description TEXT,
        video_url TEXT NOT NULL,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS formation_purchases (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        user_name TEXT NOT NULL,
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        formation_title TEXT NOT NULL,
        access_type TEXT NOT NULL CHECK(access_type IN ('pdf', 'video')),
        amount REAL NOT NULL,
        method TEXT NOT NULL CHECK(method IN ('orange_money', 'moov_money', 'wave', 'card')),
        status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'processing', 'completed', 'failed')),
        reference TEXT NOT NULL UNIQUE,
        provider_reference TEXT,
        checkout_url TEXT,
        phone TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE INDEX IF NOT EXISTS idx_opportunities_type ON opportunities(type);
      CREATE INDEX IF NOT EXISTS idx_opportunities_location ON opportunities(location);
      CREATE INDEX IF NOT EXISTS idx_applications_user_id ON applications(user_id);
      CREATE INDEX IF NOT EXISTS idx_applications_opportunity_id ON applications(opportunity_id);
      CREATE INDEX IF NOT EXISTS idx_bookmarks_user_id ON bookmarks(user_id);
      CREATE INDEX IF NOT EXISTS idx_payments_user_id ON payments(user_id);
      CREATE INDEX IF NOT EXISTS idx_payments_opportunity_id ON payments(opportunity_id);
      CREATE INDEX IF NOT EXISTS idx_paid_formations_format ON paid_formations(format);
      -- Chapitres / leçons / quiz pour les formations premium (PDF ou Vidéo)
      CREATE TABLE IF NOT EXISTS formation_chapters (
        id TEXT PRIMARY KEY,
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS formation_lessons (
        id TEXT PRIMARY KEY,
        chapter_id TEXT NOT NULL REFERENCES formation_chapters(id) ON DELETE CASCADE,
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        description TEXT,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS formation_lesson_questions (
        id TEXT PRIMARY KEY,
        lesson_id TEXT NOT NULL REFERENCES formation_lessons(id) ON DELETE CASCADE,
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        question TEXT NOT NULL,
        options TEXT NOT NULL, -- JSON array
        correct_index INTEGER NOT NULL,
        explanation TEXT,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS formation_lesson_progress (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        lesson_id TEXT NOT NULL REFERENCES formation_lessons(id) ON DELETE CASCADE,
        score INTEGER NOT NULL DEFAULT 0,
        total INTEGER NOT NULL DEFAULT 0,
        passed INTEGER NOT NULL DEFAULT 0,
        completed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(user_id, lesson_id)
      );

      CREATE TABLE IF NOT EXISTS formation_certificates (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        formation_id TEXT NOT NULL REFERENCES paid_formations(id) ON DELETE CASCADE,
        certificate_number TEXT NOT NULL UNIQUE,
        issued_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(user_id, formation_id)
      );

      -- Commandes multi-articles (marché & matériel) : une commande regroupe
      -- un ou plusieurs produits achetés ou loués en une seule transaction.
      CREATE TABLE IF NOT EXISTS orders (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        user_name TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'processing', 'paid', 'failed', 'cancelled')),
        total_amount REAL NOT NULL,
        item_count INTEGER NOT NULL DEFAULT 0,
        method TEXT,
        phone TEXT,
        reference TEXT UNIQUE,
        provider_reference TEXT,
        checkout_url TEXT,
        stock_decremented INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE TABLE IF NOT EXISTS order_items (
        id TEXT PRIMARY KEY,
        order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        opportunity_id TEXT NOT NULL,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        mode TEXT,
        quantity INTEGER NOT NULL DEFAULT 1,
        duration_days INTEGER,
        unit_price REAL NOT NULL,
        amount REAL NOT NULL
      );

      -- Historique persisté des conversations avec l'agent IA.
      CREATE TABLE IF NOT EXISTS ai_messages (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id),
        role TEXT NOT NULL CHECK(role IN ('user', 'assistant')),
        content TEXT NOT NULL,
        image_url TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE INDEX IF NOT EXISTS idx_orders_user_id ON orders(user_id);
      CREATE INDEX IF NOT EXISTS idx_order_items_order ON order_items(order_id);
      CREATE INDEX IF NOT EXISTS idx_ai_messages_user ON ai_messages(user_id, created_at);

      CREATE INDEX IF NOT EXISTS idx_paid_formation_videos_formation ON paid_formation_videos(formation_id);
      CREATE INDEX IF NOT EXISTS idx_formation_purchases_user ON formation_purchases(user_id);
      CREATE INDEX IF NOT EXISTS idx_formation_purchases_formation ON formation_purchases(formation_id);
      CREATE INDEX IF NOT EXISTS idx_formation_chapters_formation ON formation_chapters(formation_id, order_index);
      CREATE INDEX IF NOT EXISTS idx_formation_lessons_chapter ON formation_lessons(chapter_id, order_index);
      CREATE INDEX IF NOT EXISTS idx_formation_lessons_formation ON formation_lessons(formation_id);
      CREATE INDEX IF NOT EXISTS idx_formation_questions_lesson ON formation_lesson_questions(lesson_id, order_index);
      CREATE INDEX IF NOT EXISTS idx_formation_progress_user ON formation_lesson_progress(user_id, formation_id);
      CREATE INDEX IF NOT EXISTS idx_formation_certificates_user ON formation_certificates(user_id);
      CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
      CREATE INDEX IF NOT EXISTS idx_lessons_course ON lessons(course_id, order_index);
      CREATE INDEX IF NOT EXISTS idx_quizzes_lesson ON quizzes(lesson_id, order_index);
      CREATE INDEX IF NOT EXISTS idx_enrollments_user_id ON enrollments(user_id);
      CREATE INDEX IF NOT EXISTS idx_lesson_progress_enrollment ON lesson_progress(enrollment_id);
    `;

    db.exec(schema, (err) => {
      if (err) reject(err);
      else resolve();
    });
  });

  // Add columns introduced after the first release to existing databases.
  await ensureColumn('opportunities', 'price', 'REAL');
  await ensureColumn('opportunities', 'material_mode', "TEXT DEFAULT 'both'");
  await ensureColumn('opportunities', 'google_form_url', 'TEXT');
  await ensureColumn('opportunities', 'quantity', 'INTEGER DEFAULT 1');
  await ensureColumn('opportunities', 'image_urls', 'TEXT');
  await ensureColumn('opportunities', 'status', "TEXT DEFAULT 'approved'");
  await ensureColumn('payments', 'quantity', 'INTEGER NOT NULL DEFAULT 1');
  await ensureColumn('payments', 'stock_decremented', 'INTEGER NOT NULL DEFAULT 0');
  await ensureColumn('payments', 'duration_days', 'INTEGER');

  // The first schema used CHECK(type IN (..., 'ferme', ...)) and later added
  // NGO projects. SQLite cannot alter a CHECK constraint or drop a column
  // easily, so rebuild the opportunities table when an old shape is detected.
  await migrateLegacyTables();

  console.log('✅ Database initialized');
}

async function ensureColumn(table, column, definition) {
  const columns = await all(`PRAGMA table_info(${table})`);
  if (!columns.some((c) => c.name === column)) {
    await run(`ALTER TABLE ${table} ADD COLUMN ${column} ${definition}`);
  }
}

async function migrateLegacyTables() {
  const oppRow = await get("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'opportunities'");
  const payRow = await get("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'payments'");
  const rebuildOpp = !!oppRow &&
    (oppRow.sql.includes("'ferme'") ||
      oppRow.sql.includes("'ong'") ||
      oppRow.sql.includes('objective'));
  const rebuildPay = !!payRow && !payRow.sql.includes("'wave'");

  if (!rebuildOpp && !rebuildPay) return;

  await run('PRAGMA foreign_keys = OFF');
  try {
    if (rebuildOpp) {
      // NGO projects are no longer part of the application. Remove their
      // dependent records before dropping the old table.
      await run(`
        DELETE FROM bookmarks
        WHERE opportunity_id IN (SELECT id FROM opportunities WHERE type = 'ong')
      `);
      await run(`
        DELETE FROM applications
        WHERE opportunity_id IN (SELECT id FROM opportunities WHERE type = 'ong')
      `);
      await run(`
        DELETE FROM payments
        WHERE opportunity_id IN (SELECT id FROM opportunities WHERE type = 'ong')
      `);

      await run(`
        CREATE TABLE opportunities_migrated (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          location TEXT NOT NULL,
          organization TEXT NOT NULL,
          type TEXT NOT NULL CHECK(type IN ('emploi', 'formation', 'materiel', 'marche')),
          salary TEXT,
          price REAL,
          material_mode TEXT DEFAULT 'both',
          quantity INTEGER DEFAULT 1,
          requirements TEXT,
          skills TEXT,
          icon TEXT DEFAULT '💼',
          latitude REAL,
          longitude REAL,
          image_url TEXT,
          image_urls TEXT,
          video_url TEXT,
          pdf_url TEXT,
          ppt_url TEXT,
          google_form_url TEXT,
          phone_number TEXT,
          whatsapp_number TEXT,
          created_by TEXT REFERENCES users(id),
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
      `);
      await run(`
        INSERT INTO opportunities_migrated (
          id, title, description, location, organization, type, salary, price,
          material_mode, quantity, requirements, skills, icon, latitude,
          longitude, image_url, image_urls, video_url, pdf_url, ppt_url,
          google_form_url, phone_number, whatsapp_number, created_by, created_at, updated_at
        )
        SELECT id, title, description, location, organization,
          CASE WHEN type = 'ferme' THEN 'marche' ELSE type END,
          salary, price, material_mode, COALESCE(quantity, 1),
          requirements, skills, icon, latitude, longitude, image_url, image_urls,
          video_url, pdf_url, ppt_url, google_form_url, phone_number, whatsapp_number,
          created_by, created_at, updated_at
        FROM opportunities
        WHERE type <> 'ong'
      `);
      await run('DROP TABLE opportunities');
      await run('ALTER TABLE opportunities_migrated RENAME TO opportunities');
      await run('CREATE INDEX IF NOT EXISTS idx_opportunities_type ON opportunities(type)');
      await run('CREATE INDEX IF NOT EXISTS idx_opportunities_location ON opportunities(location)');
    }

    if (rebuildPay) {
      await run(`
        CREATE TABLE payments_migrated (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL REFERENCES users(id),
          user_name TEXT NOT NULL,
          opportunity_id TEXT NOT NULL REFERENCES opportunities(id),
          opportunity_title TEXT NOT NULL,
          amount REAL NOT NULL,
          quantity INTEGER NOT NULL DEFAULT 1,
          method TEXT NOT NULL CHECK(method IN ('orange_money', 'moov_money', 'wave', 'card')),
          mode TEXT,
          status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'processing', 'completed', 'failed')),
          reference TEXT NOT NULL UNIQUE,
          provider_reference TEXT,
          checkout_url TEXT,
          phone TEXT,
          stock_decremented INTEGER NOT NULL DEFAULT 0,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
      `);
      await run(`
        INSERT INTO payments_migrated (
          id, user_id, user_name, opportunity_id, opportunity_title, amount,
          quantity, method, mode, status, reference, provider_reference,
          checkout_url, phone, stock_decremented, created_at, updated_at
        )
        SELECT id, user_id, user_name, opportunity_id, opportunity_title, amount,
          COALESCE(quantity, 1), method, mode, status, reference, provider_reference,
          checkout_url, phone, COALESCE(stock_decremented, 0), created_at, updated_at
        FROM payments
      `);
      await run('DROP TABLE payments');
      await run('ALTER TABLE payments_migrated RENAME TO payments');
      await run('CREATE INDEX IF NOT EXISTS idx_payments_user_id ON payments(user_id)');
      await run('CREATE INDEX IF NOT EXISTS idx_payments_opportunity_id ON payments(opportunity_id)');
    }
  } finally {
    await run('PRAGMA foreign_keys = ON');
  }

  console.log('✅ Legacy tables migrated (marché + Wave + suppression ONG)');
}

// Query helpers
const queries = {
  // Users
  getUserByEmail: (email) => get('SELECT * FROM users WHERE email = ?', [email]),
  getUserById: (id) => get('SELECT id, name, email, phone, location, is_admin, avatar_url, created_at FROM users WHERE id = ?', [id]),
  createUser: (id, name, email, phone, location, passwordHash, isAdmin) =>
    run('INSERT INTO users (id, name, email, phone, location, password_hash, is_admin) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [id, name, email, phone, location, passwordHash, isAdmin]),
  updateUser: (name, email, phone, location, avatarUrl, id) =>
    run('UPDATE users SET name = ?, email = ?, phone = ?, location = ?, avatar_url = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
      [name, email, phone, location, avatarUrl, id]),
  getAllUsers: () => all('SELECT id, name, email, phone, location, is_admin, avatar_url, created_at FROM users'),

  // Opportunities
  getAllOpportunities: (approvedOnly = false) => all(
    approvedOnly
      ? `SELECT * FROM opportunities WHERE COALESCE(status, 'approved') = 'approved' ORDER BY created_at DESC`
      : 'SELECT * FROM opportunities ORDER BY created_at DESC'
  ),
  getOpportunityById: (id) => get('SELECT * FROM opportunities WHERE id = ?', [id]),
  getOpportunitiesByType: (type, approvedOnly = false) => all(
    approvedOnly
      ? `SELECT * FROM opportunities WHERE type = ? AND COALESCE(status, 'approved') = 'approved' ORDER BY created_at DESC`
      : 'SELECT * FROM opportunities WHERE type = ? ORDER BY created_at DESC',
    [type]
  ),
  searchOpportunities: (term, approvedOnly = false) => all(
    approvedOnly
      ? `SELECT * FROM opportunities WHERE COALESCE(status, 'approved') = 'approved' AND (title LIKE ? OR organization LIKE ? OR description LIKE ? OR location LIKE ?) ORDER BY created_at DESC`
      : `SELECT * FROM opportunities WHERE title LIKE ? OR organization LIKE ? OR description LIKE ? OR location LIKE ? ORDER BY created_at DESC`,
    [term, term, term, term]
  ),
  updateOpportunityStatus: (status, id) => run(
    'UPDATE opportunities SET status = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?', [status, id]
  ),
  createOpportunity: (opp) => run(
    `INSERT INTO opportunities (id, title, description, location, organization, type, price, material_mode, quantity, requirements, skills, icon, latitude, longitude, image_url, image_urls, video_url, pdf_url, ppt_url, google_form_url, phone_number, whatsapp_number, status, created_by)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [opp.id, opp.title, opp.description, opp.location, opp.organization, opp.type, opp.price,
     opp.material_mode, opp.quantity, opp.requirements, opp.skills, opp.icon, opp.latitude,
     opp.longitude, opp.image_url, opp.image_urls, opp.video_url, opp.pdf_url, opp.ppt_url, opp.google_form_url,
     opp.phone_number, opp.whatsapp_number, opp.status || 'approved', opp.created_by]
  ),
  updateOpportunity: (opp, id) => run(
    `UPDATE opportunities SET title = ?, description = ?, location = ?, organization = ?, type = ?, price = ?, material_mode = ?, quantity = ?, requirements = ?, skills = ?, icon = ?, latitude = ?, longitude = ?, image_url = ?, image_urls = ?, video_url = ?, pdf_url = ?, ppt_url = ?, google_form_url = ?, phone_number = ?, whatsapp_number = ?, status = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?`,
    [opp.title, opp.description, opp.location, opp.organization, opp.type, opp.price,
     opp.material_mode, opp.quantity, opp.requirements, opp.skills, opp.icon, opp.latitude,
     opp.longitude, opp.image_url, opp.image_urls, opp.video_url, opp.pdf_url, opp.ppt_url, opp.google_form_url,
     opp.phone_number, opp.whatsapp_number, opp.status || 'approved', id]
  ),
  deleteOpportunity: (id) => run('DELETE FROM opportunities WHERE id = ?', [id]),

  // Applications
  createApplication: (app) => run(
    'INSERT INTO applications (id, user_id, user_name, user_email, opportunity_id, opportunity_title, status) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [app.id, app.user_id, app.user_name, app.user_email, app.opportunity_id, app.opportunity_title, app.status]
  ),
  getUserApplications: (userId) => all('SELECT * FROM applications WHERE user_id = ? ORDER BY timestamp DESC', [userId]),
  getApplicationById: (id) => get('SELECT * FROM applications WHERE id = ?', [id]),
  getAllApplications: () => all('SELECT * FROM applications ORDER BY timestamp DESC'),
  updateApplicationStatus: (status, id) => run('UPDATE applications SET status = ? WHERE id = ?', [status, id]),

  // Bookmarks
  isBookmarked: (userId, oppId) => get('SELECT 1 FROM bookmarks WHERE user_id = ? AND opportunity_id = ?', [userId, oppId]),
  addBookmark: (id, userId, oppId) => run('INSERT INTO bookmarks (id, user_id, opportunity_id) VALUES (?, ?, ?)', [id, userId, oppId]),
  removeBookmark: (userId, oppId) => run('DELETE FROM bookmarks WHERE user_id = ? AND opportunity_id = ?', [userId, oppId]),
  getUserBookmarks: (userId) => all(
    `SELECT o.* FROM opportunities o INNER JOIN bookmarks b ON o.id = b.opportunity_id WHERE b.user_id = ? ORDER BY b.created_at DESC`,
    [userId]
  ),

  // Payments
  createPayment: (p) => run(
    `INSERT INTO payments (id, user_id, user_name, opportunity_id, opportunity_title, amount, quantity, duration_days, method, mode, status, reference, provider_reference, checkout_url, phone)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [p.id, p.user_id, p.user_name, p.opportunity_id, p.opportunity_title, p.amount, p.quantity || 1,
     p.duration_days || null, p.method, p.mode, p.status, p.reference, p.provider_reference, p.checkout_url, p.phone]
  ),
  getPaymentById: (id) => get('SELECT * FROM payments WHERE id = ?', [id]),
  getPaymentByReference: (reference) => get('SELECT * FROM payments WHERE reference = ?', [reference]),
  getUserPayments: (userId) => all('SELECT * FROM payments WHERE user_id = ? ORDER BY created_at DESC', [userId]),
  getAllPayments: () => all('SELECT * FROM payments ORDER BY created_at DESC'),
  updatePaymentStatus: (status, providerReference, id) => run(
    'UPDATE payments SET status = ?, provider_reference = COALESCE(?, provider_reference), updated_at = CURRENT_TIMESTAMP WHERE id = ?',
    [status, providerReference || null, id]
  ),
  claimPaymentStock: (id) => run(
    'UPDATE payments SET stock_decremented = 1 WHERE id = ? AND stock_decremented = 0', [id]
  ),
  decrementOpportunityQuantity: (id, quantity) => run(
    'UPDATE opportunities SET quantity = MAX(COALESCE(quantity, 0) - ?, 0), updated_at = CURRENT_TIMESTAMP WHERE id = ?',
    [quantity, id]
  ),

  // Paid formations (PDF / video premium content)
  getAllPaidFormations: () => all(
    `SELECT f.*,
       (SELECT COUNT(*) FROM paid_formation_videos v WHERE v.formation_id = f.id) AS videos_count
     FROM paid_formations f ORDER BY f.created_at DESC`
  ),
  getPaidFormationById: (id) => get(
    `SELECT f.*,
       (SELECT COUNT(*) FROM paid_formation_videos v WHERE v.formation_id = f.id) AS videos_count
     FROM paid_formations f WHERE f.id = ?`, [id]
  ),
  createPaidFormation: (f) => run(
    `INSERT INTO paid_formations
       (id, title, description, cover_image_url, format, pdf_summary, pdf_url, pdf_price, video_price, created_by)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [f.id, f.title, f.description, f.cover_image_url || null, f.format,
     f.pdf_summary || null, f.pdf_url || null, f.pdf_price || null,
     f.video_price || null, f.created_by || null]
  ),
  updatePaidFormation: (f, id) => run(
    `UPDATE paid_formations SET title = ?, description = ?, cover_image_url = ?, format = ?,
       pdf_summary = ?, pdf_url = ?, pdf_price = ?, video_price = ?, updated_at = CURRENT_TIMESTAMP
     WHERE id = ?`,
    [f.title, f.description, f.cover_image_url || null, f.format,
     f.pdf_summary || null, f.pdf_url || null, f.pdf_price || null,
     f.video_price || null, id]
  ),
  deletePaidFormation: (id) => run('DELETE FROM paid_formations WHERE id = ?', [id]),

  getFormationVideos: (formationId) => all(
    'SELECT * FROM paid_formation_videos WHERE formation_id = ? ORDER BY order_index ASC, rowid ASC',
    [formationId]
  ),
  getFormationVideoById: (id) => get('SELECT * FROM paid_formation_videos WHERE id = ?', [id]),
  getFormationVideoByFile: (filename) => get(
    "SELECT * FROM paid_formation_videos WHERE video_url LIKE '%' || ?", [`/files/${filename}`]
  ),
  getPaidFormationByFile: (filename) => get(
    "SELECT * FROM paid_formations WHERE pdf_url LIKE '%' || ?", [`/files/${filename}`]
  ),
  createFormationVideo: (v) => run(
    `INSERT INTO paid_formation_videos (id, formation_id, title, description, video_url, order_index)
     VALUES (?, ?, ?, ?, ?, ?)`,
    [v.id, v.formation_id, v.title, v.description || null, v.video_url, v.order_index || 0]
  ),
  updateFormationVideo: (v, id) => run(
    'UPDATE paid_formation_videos SET title = ?, description = ?, video_url = ?, order_index = ? WHERE id = ?',
    [v.title, v.description || null, v.video_url, v.order_index || 0, id]
  ),
  deleteFormationVideo: (id) => run('DELETE FROM paid_formation_videos WHERE id = ?', [id]),

  createFormationPurchase: (p) => run(
    `INSERT INTO formation_purchases
       (id, user_id, user_name, formation_id, formation_title, access_type, amount, method,
        status, reference, provider_reference, checkout_url, phone)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [p.id, p.user_id, p.user_name, p.formation_id, p.formation_title, p.access_type,
     p.amount, p.method, p.status, p.reference, p.provider_reference || null,
     p.checkout_url || null, p.phone || null]
  ),
  getFormationPurchaseById: (id) => get('SELECT * FROM formation_purchases WHERE id = ?', [id]),
  getFormationPurchaseByReference: (reference) => get(
    'SELECT * FROM formation_purchases WHERE reference = ?', [reference]
  ),
  getUserFormationPurchases: (userId) => all(
    'SELECT * FROM formation_purchases WHERE user_id = ? ORDER BY created_at DESC', [userId]
  ),
  getAllFormationPurchases: () => all(
    'SELECT * FROM formation_purchases ORDER BY created_at DESC'
  ),
  getFormationAccess: (userId, formationId, accessType) => get(
    `SELECT * FROM formation_purchases
     WHERE user_id = ? AND formation_id = ? AND access_type = ? AND status = 'completed'
     ORDER BY created_at DESC LIMIT 1`,
    [userId, formationId, accessType]
  ),
  updateFormationPurchaseStatus: (status, providerReference, id) => run(
    `UPDATE formation_purchases SET status = ?, provider_reference = COALESCE(?, provider_reference),
       updated_at = CURRENT_TIMESTAMP WHERE id = ?`,
    [status, providerReference || null, id]
  ),

  // Notifications
  createNotification: (n) => run(
    'INSERT INTO notifications (id, user_id, title, body, type, data) VALUES (?, ?, ?, ?, ?, ?)',
    [n.id, n.user_id, n.title, n.body, n.type, n.data || null]
  ),
  getUserNotifications: (userId) => all(
    'SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC, rowid DESC', [userId]
  ),
  getNotificationById: (id) => get('SELECT * FROM notifications WHERE id = ?', [id]),
  markNotificationRead: (id) => run('UPDATE notifications SET is_read = 1 WHERE id = ?', [id]),
  markAllNotificationsRead: (userId) => run('UPDATE notifications SET is_read = 1 WHERE user_id = ?', [userId]),
  countUnreadNotifications: (userId) => get('SELECT COUNT(*) AS count FROM notifications WHERE user_id = ? AND is_read = 0', [userId]),

  // Courses (formations définies par l'administrateur)
  getAllCourses: () => all(
    `SELECT c.*,
       (SELECT COUNT(*) FROM lessons l WHERE l.course_id = c.id) AS lessons_count,
       (SELECT COUNT(*) FROM enrollments e WHERE e.course_id = c.id) AS enrollments_count
     FROM courses c ORDER BY c.created_at DESC`
  ),
  getCourseById: (id) => get(
    `SELECT c.*,
       (SELECT COUNT(*) FROM lessons l WHERE l.course_id = c.id) AS lessons_count
     FROM courses c WHERE c.id = ?`, [id]
  ),
  createCourse: (c) => run(
    'INSERT INTO courses (id, title, description, category, icon, created_by) VALUES (?, ?, ?, ?, ?, ?)',
    [c.id, c.title, c.description || null, c.category || null, c.icon || '📚', c.created_by || null]
  ),
  updateCourse: (c, id) => run(
    'UPDATE courses SET title = ?, description = ?, category = ?, icon = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
    [c.title, c.description || null, c.category || null, c.icon || '📚', id]
  ),
  deleteCourse: (id) => run('DELETE FROM courses WHERE id = ?', [id]),

  // Lessons
  getLessonsByCourse: (courseId) => all('SELECT * FROM lessons WHERE course_id = ? ORDER BY order_index ASC, rowid ASC', [courseId]),
  getLessonById: (id) => get('SELECT * FROM lessons WHERE id = ?', [id]),
  createLesson: (l) => run(
    'INSERT INTO lessons (id, course_id, title, content, order_index) VALUES (?, ?, ?, ?, ?)',
    [l.id, l.course_id, l.title, l.content, l.order_index || 0]
  ),
  updateLesson: (l, id) => run(
    'UPDATE lessons SET title = ?, content = ?, order_index = ? WHERE id = ?',
    [l.title, l.content, l.order_index || 0, id]
  ),
  deleteLesson: (id) => run('DELETE FROM lessons WHERE id = ?', [id]),

  // Quizzes
  getQuizzesByLesson: (lessonId) => all('SELECT * FROM quizzes WHERE lesson_id = ? ORDER BY order_index ASC, rowid ASC', [lessonId]),
  getQuizById: (id) => get('SELECT * FROM quizzes WHERE id = ?', [id]),
  createQuiz: (q) => run(
    'INSERT INTO quizzes (id, lesson_id, question, options, correct_index, order_index) VALUES (?, ?, ?, ?, ?, ?)',
    [q.id, q.lesson_id, q.question, q.options, q.correct_index, q.order_index || 0]
  ),
  updateQuiz: (q, id) => run(
    'UPDATE quizzes SET question = ?, options = ?, correct_index = ?, order_index = ? WHERE id = ?',
    [q.question, q.options, q.correct_index, q.order_index || 0, id]
  ),
  deleteQuiz: (id) => run('DELETE FROM quizzes WHERE id = ?', [id]),

  // Enrollments & progress
  createEnrollment: (e) => run(
    'INSERT INTO enrollments (id, user_id, course_id) VALUES (?, ?, ?)', [e.id, e.user_id, e.course_id]
  ),
  getEnrollmentById: (id) => get(
    `SELECT e.*, c.title AS course_title, c.icon AS course_icon, c.category AS course_category,
       u.name AS user_name, u.email AS user_email
     FROM enrollments e
     JOIN courses c ON c.id = e.course_id
     JOIN users u ON u.id = e.user_id
     WHERE e.id = ?`, [id]
  ),
  getUserEnrollments: (userId) => all(
    `SELECT e.*, c.title AS course_title, c.description AS course_description,
       c.icon AS course_icon, c.category AS course_category,
       (SELECT COUNT(*) FROM lessons l WHERE l.course_id = c.id) AS lessons_count,
       (SELECT COUNT(*) FROM lesson_progress p WHERE p.enrollment_id = e.id AND p.passed = 1) AS completed_lessons,
       (SELECT id FROM certificates cert WHERE cert.enrollment_id = e.id) AS certificate_id
     FROM enrollments e JOIN courses c ON c.id = e.course_id
     WHERE e.user_id = ? ORDER BY e.enrolled_at DESC`, [userId]
  ),
  getEnrollmentByUserAndCourse: (userId, courseId) => get(
    'SELECT * FROM enrollments WHERE user_id = ? AND course_id = ?', [userId, courseId]
  ),
  getProgressByEnrollment: (enrollmentId) => all(
    'SELECT * FROM lesson_progress WHERE enrollment_id = ?', [enrollmentId]
  ),
  getProgressForLesson: (enrollmentId, lessonId) => get(
    'SELECT * FROM lesson_progress WHERE enrollment_id = ? AND lesson_id = ?', [enrollmentId, lessonId]
  ),
  upsertLessonProgress: (p) => run(
    `INSERT INTO lesson_progress (id, enrollment_id, lesson_id, score, total, passed)
     VALUES (?, ?, ?, ?, ?, ?)
     ON CONFLICT(enrollment_id, lesson_id) DO UPDATE SET
       score = excluded.score, total = excluded.total, passed = excluded.passed,
       completed_at = CURRENT_TIMESTAMP`,
    [p.id, p.enrollment_id, p.lesson_id, p.score, p.total, p.passed]
  ),
  completeEnrollment: (id) => run(
    'UPDATE enrollments SET status = ?, completed_at = CURRENT_TIMESTAMP WHERE id = ?', ['completed', id]
  ),

  // Certificates
  createCertificate: (c) => run(
    'INSERT INTO certificates (id, enrollment_id, user_id, course_id, certificate_number) VALUES (?, ?, ?, ?, ?)',
    [c.id, c.enrollment_id, c.user_id, c.course_id, c.certificate_number]
  ),
  getCertificateById: (id) => get('SELECT * FROM certificates WHERE id = ?', [id]),
  getCertificateByEnrollment: (enrollmentId) => get('SELECT * FROM certificates WHERE enrollment_id = ?', [enrollmentId]),

  // Stats
  getStats: () => all('SELECT key, value FROM stats'),
  upsertStat: (key, value) => run('INSERT OR REPLACE INTO stats (key, value) VALUES (?, ?)', [key, value]),

  // Orders (commandes marché & matériel)
  createOrder: (o) => run(
    `INSERT INTO orders (id, user_id, user_name, status, total_amount, item_count)
     VALUES (?, ?, ?, ?, ?, ?)`,
    [o.id, o.user_id, o.user_name, o.status || 'pending', o.total_amount, o.item_count || 0]
  ),
  createOrderItem: (item) => run(
    `INSERT INTO order_items (id, order_id, opportunity_id, title, type, mode, quantity, duration_days, unit_price, amount)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [item.id, item.order_id, item.opportunity_id, item.title, item.type, item.mode || null,
     item.quantity || 1, item.duration_days || null, item.unit_price, item.amount]
  ),
  getOrderById: (id) => get('SELECT * FROM orders WHERE id = ?', [id]),
  getOrderByReference: (reference) => get('SELECT * FROM orders WHERE reference = ?', [reference]),
  getOrderItems: (orderId) => all('SELECT * FROM order_items WHERE order_id = ?', [orderId]),
  getUserOrders: (userId) => all('SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC', [userId]),
  getAllOrders: () => all('SELECT * FROM orders ORDER BY created_at DESC'),
  updateOrderPayment: (o, id) => run(
    `UPDATE orders SET method = ?, phone = ?, reference = ?, provider_reference = ?,
       checkout_url = ?, status = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?`,
    [o.method || null, o.phone || null, o.reference || null, o.provider_reference || null,
     o.checkout_url || null, o.status, id]
  ),
  updateOrderStatus: (status, id) => run(
    'UPDATE orders SET status = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?', [status, id]
  ),
  claimOrderStock: (id) => run(
    'UPDATE orders SET stock_decremented = 1 WHERE id = ? AND stock_decremented = 0', [id]
  ),
  markOrderPaidByReference: (reference) => run(
    `UPDATE orders SET status = 'paid', stock_decremented = 1, updated_at = CURRENT_TIMESTAMP
     WHERE reference = ? AND status <> 'paid'`, [reference]
  ),

  // AI conversation history
  addAiMessage: (m) => run(
    'INSERT INTO ai_messages (id, user_id, role, content, image_url) VALUES (?, ?, ?, ?, ?)',
    [m.id, m.user_id, m.role, m.content, m.image_url || null]
  ),
  getAiMessages: (userId, limit = 100) => all(
    'SELECT id, role, content, image_url, created_at FROM ai_messages WHERE user_id = ? ORDER BY created_at ASC, rowid ASC LIMIT ?',
    [userId, limit]
  ),
  clearAiMessages: (userId) => run('DELETE FROM ai_messages WHERE user_id = ?', [userId]),
};

module.exports = { db, run, get, all, initDB, queries };
