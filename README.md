# BURKINDI AGRO MAP - Application Mobile

Application mobile Flutter pour la plateforme d'opportunités agricoles au Burkina Faso.

## 🌾 Description

BURKINDI AGRO MAP connecte les jeunes ruraux burkinabè avec des opportunités agricoles à travers une interface mobile intuitive et moderne.

## ✨ Fonctionnalités

- **Authentification JWT** - Connexion sécurisée avec tokens et rôles (user/admin)
- **Tableau de bord** - Statistiques en temps réel
- **Carte des opportunités** - Visualisation géographique et filtres interactifs
- **Détails d'annonces** - Informations complètes sur les opportunités
- **Navigation fluide** - Bottom navigation et transitions animées
- **Contact direct** - Appels téléphoniques et WhatsApp depuis l'app
- **Admin dashboard** - Gestion des annonces, candidatures, paiements et formations
- **Prix fixés par l'administrateur** - Emplois et formations gratuits, matériel payant
- **Paiements** - Orange Money, Moov Money et carte bancaire (mode démo par défaut)
- **Candidatures acceptées** - Notification envoyée à l'utilisateur dès qu'une candidature est acceptée
- **Formations** - Parcours d'apprentissage complet : leçon + quiz, puis leçon suivante, certificat PDF

## 🚀 Lancer l'application

```bash
# Installer les dépendances
flutter pub get

# Générer les adaptateurs Hive
flutter packages pub run build_runner build

# Lancer sur Linux
flutter run -d linux

# Lancer sur Android
flutter run -d android

# Lancer sur iOS (macOS uniquement)
flutter run -d ios
```

## 🔧 Technologies

- **Flutter** ^3.10.4 - Framework mobile cross-platform
- **Backend**:
  - Node.js / Express.js - API REST
  - SQLite3 - Base de données relationnelle
  - JWT (jsonwebtoken) - Authentification sécurisée
  - bcryptjs - Hachage des mots de passe
  - Winston - Logs serveur
  - express-rate-limit - Rate limiting
- **Supabase** - Configuration et variables d'environnement
- **OpenStreetMap** (flutter_map) - Visualisation géographique
- **SharedPreferences** - Stockage local des tokens et préférences

## 📂 Structure

```
lib/
├── main.dart              # Point d'entrée + initialisation API
├── constants/             # Design system + configuration
├── models/                # Modèles de données (Opportunity, User, Application, FAQ)
├── data/                  # Données statiques (FAQ)
├── services/              # Service API (HTTP client singleton)
├── providers/             # Riverpod (auth, locale, opportunities)
├── screens/               # 14 écrans de l'application
├── widgets/               # Composants réutilisables (button, card, bottom nav)
└── utils/                 # Rate limiter utilitaire

backend/
└── functions/             # Cloud Functions TypeScript
    ├── index.ts          # Fonctions serverless
    ├── package.json      # Dépendances npm
    └── tsconfig.json     # Config TypeScript
```

## 🔐 Configuration

> ⚠️ **Les fichiers `.env` ne sont pas inclus dans le dépôt** (ils sont ignorés par Git pour
> ne pas publier de secrets). Après un `git clone`, vous **devez** créer `backend/.env`
> sinon le serveur démarre mais **la création de compte et la connexion échouent** (HTTP 500).

1. Créer `backend/.env` (le serveur lit ce fichier précisément, pas celui de la racine) :

   ```bash
   # Linux / macOS / Git Bash
   cd backend
   cat > .env <<EOF
   PORT=3000
   JWT_SECRET=$(openssl rand -hex 32)
   JWT_EXPIRES_IN=7d
   NODE_ENV=development
   EOF
   ```

   Sur **Windows (PowerShell)** :

   ```powershell
   cd backend
   $secret = -join ((1..64) | ForEach-Object { '{0:x}' -f (Get-Random -Max 16) })
   @"
   PORT=3000
   JWT_SECRET=$secret
   JWT_EXPIRES_IN=7d
   NODE_ENV=development
   "@ | Set-Content .env
   ```

   Ou simplement copier le modèle et l'éditer :

   ```bash
   cd backend
   cp ../.env.example .env
   nano .env    # remplacez your_jwt_secret_here par un secret aléatoire
   ```

   Contenu minimal attendu dans `backend/.env` :

   ```
   PORT=3000
   JWT_SECRET=un_secret_long_et_aleatoire_ici
   JWT_EXPIRES_IN=7d
   NODE_ENV=development
   ```

   Vérification : `cat backend/.env` doit afficher `JWT_SECRET=` suivi d'une valeur (le
   fichier doit s'appeler `.env` et non `.env.txt`).

2. Installer les dépendances backend:
   ```bash
   cd backend
   npm install
   npm run seed   # Optionnel : crée uniquement le compte admin (aucune donnée fictive)
   ```
3. Lancer le serveur API:
   ```bash
   npm run dev    # Développement avec hot-reload
   # ou
   npm start      # Production
   ```
4. Vérifier que le serveur répond :
   ```bash
   curl http://127.0.0.1:3000/api/health
   # → {"status":"ok", ...}
   ```

### Connecter l'APK au serveur

Par défaut, l'application pointe vers `http://127.0.0.1:3000/api`. Sur un téléphone, `127.0.0.1` désigne le téléphone lui-même : un APK installé ne peut donc pas joindre le serveur du PC avec cette adresse.

Indiquez l'adresse du serveur au moment de la compilation :

```bash
# Même Wi-Fi : détecte automatiquement l'IP du PC
./scripts/build_apk.sh

# URL explicite
./scripts/build_apk.sh http://192.168.1.50:3000/api

# Serveur public (recommandé pour distribuer l'application)
./scripts/build_apk.sh https://api.mondomaine.com/api
```

L'APK est généré dans `build/app/outputs/flutter-apk/app-release.apk`.

Pour un test en USB sans reconstruire l'APK, redirigez le port avec ADB :

```bash
adb reverse tcp:3000 tcp:3000
```

Cette redirection ne fonctionne que tant que le téléphone reste connecté en USB. Pour un test en Wi-Fi, vérifiez que `http://<ip-du-pc>:3000/api/health` s'ouvre depuis le navigateur du téléphone et autorisez le port 3000 dans le pare-feu.

## 🐛 Dépannage : créer un compte / se connecter échoue

| Symptôme | Cause | Solution |
|---|---|---|
| `500 Internal server error` à l'inscription ou à la connexion | Fichier `backend/.env` absent (non poussé sur Git) | Créer `backend/.env` avec `JWT_SECRET` — voir § Configuration |
| Erreur réseau, timeout, « connection refused » | Serveur API pas lancé | `cd backend && npm install && npm run dev` |
| `429 Too many login attempts` | Rate limiter : 10 tentatives / 15 min sur `/api/auth/*` | Attendre 15 min ou redémarrer le serveur |
| `email-already-in-use` (409) | L'adresse est déjà inscrite | Se connecter à la place, ou utiliser une autre adresse |
| Fonctionne sur PC, échoue sur téléphone | APK compilé avec `127.0.0.1` (désigne le téléphone lui-même) | Recompiler avec `./scripts/build_apk.sh` — voir § Connecter l'APK |
| HTTP 429 sur toutes les requêtes | Limite globale : 100 requêtes / 15 min sur `/api/` | Attendre ou redémarrer le serveur |

**Diagnostic rapide** — à lancer sur la machine du serveur :

```bash
# 1. Le serveur répond-il ?
curl http://127.0.0.1:3000/api/health

# 2. Le fichier de config est-il présent ?
cat backend/.env | grep JWT_SECRET

# 3. L'inscription fonctionne-t-elle ? (doit renvoyer 201, pas 500)
curl -X POST http://127.0.0.1:3000/api/auth/signup \
  -H 'Content-Type: application/json' \
  -d '{"name":"Test","email":"test@example.com","password":"password123"}'
```

Si l'étape 3 renvoie `500`, le problème est presque toujours `backend/.env` manquant ou
`JWT_SECRET` vide. Redémarrez le serveur après correction (`npm run dev`).

## 💰 Règles métier et paiements

- **Emplois et formations** : toujours gratuits, aucun salaire ni prix n'est affiché. L'utilisateur postule (ou s'inscrit gratuitement à une formation).
- **Matériel** : le prix en FCFA est fixé par l'administrateur, ainsi que le mode proposé (`achat`, `location` ou les deux), le stock et 2 à 3 images. Le bouton « Postuler » est remplacé par « Payer », qui ouvre l'écran de paiement. Le montant envoyé par le client est ignoré : le serveur relit toujours le prix de la base.
- **Marché** : produits en achat uniquement, avec prix, stock et 2 à 3 images. Le stock est décrémenté après un paiement complété.
- **Formations premium** : PDF complet ou vidéos payantes, avec un paiement séparé pour chaque format. Le résumé du PDF et la première vidéo restent gratuits.
- **Moyens de paiement** : Orange Money, Moov Money, Wave et carte bancaire. Aucune donnée de carte n'est collectée par l'app (page hébergée par le PSP en mode live).

### Mode démo (par défaut)

`PAYMENT_MODE=demo` : les paiements sont simulés de bout en bout. Un reçu avec une référence est affiché et la transaction apparaît dans l'onglet « Paiements » du tableau de bord admin. Aucun débit réel n'est effectué.

### Passage en mode live

1. Mettre `PAYMENT_MODE=live` dans `.env`.
2. Renseigner les variables `ORANGE_MONEY_*`, `MOOV_MONEY_*`, `CARD_*` et `PAYMENT_WEBHOOK_SECRET` (voir `.env.example`).
3. Chaque API marchande reçoit `amount`, `currency: XOF`, `reference`, `phone`, `merchantId` et doit répondre `{ status, transactionId, checkoutUrl }`.
4. Les callbacks sont envoyés en `POST /api/payments/webhook/:provider` avec l'en-tête `X-Payment-Signature` (HMAC-SHA256 du corps JSON avec `PAYMENT_WEBHOOK_SECRET`).

> ⚠️ Les intégrations live nécessitent des identifiants marchands et les URLs officielles de vos opérateurs/PSP. Sans ces valeurs, le serveur répond `503 PROVIDER_NOT_CONFIGURED` plutôt que de simuler un paiement.

## 🎓 Formations et certificats

### Fonctionnement
1. **L'administrateur** crée une formation via `POST /api/courses` (titre, description, catégorie) puis gère les leçons (`POST /api/courses/:id/lessons`) et les quiz (`POST /api/courses/lessons/:lessonId/quizzes`).
2. L'**utilisateur** consulte le catalogue (`GET /api/courses`), choisit la formation qui correspond à son besoin et s'inscrit (`POST /api/enrollments`).
3. La leçon 1 est suivie du quiz. Une fois validé, l'utilisateur passe à la leçon suivante (`POST /api/enrollments/:id/lessons/:lessonId/complete`). Les leçons sont débloquées dans l'ordre.
4. À la fin, un **certificat** est généré (`pdfkit`) et téléchargeable en PDF (`GET /api/certificates/:id/pdf`).

### Notifications
- `PUT /api/applications/:id/status` envoie une notification à l'utilisateur (acceptée / refusée).
- La fin de formation envoie une notification de certificat disponible.

## 📱 Backend Déploiement

Voir [backend/DEPLOYMENT.md](backend/DEPLOYMENT.md) pour déployer l'API avec Docker.

## 🎨 Design System

- **Couleurs** : Vert (#2D5016, #4A7C2C), Orange (#E67E22), Crème (#F5F1E8)
- **Typographie** : Google Fonts (Inter/Roboto)
- **Composants** : Material Design 3

## 👨‍💼 Devenir Administrateur

Voir [ADMIN_SETUP.md](ADMIN_SETUP.md) pour les instructions détaillées.

## 📝 Sécurité

- Règles Firestore avec validation de données
- Authentication Firebase
- Storage avec nettoyage automatique
- Rate limiting sur API calls

## 🔄 Mode Hors-Ligne (À venir)

- Cache local avec SharedPreferences
- Synchronisation automatique prévue

## 📊 Monitoring

- **Winston** : Logs backend structurés (fichiers error.log + combined.log)
- **Morgan** : Logs HTTP

---

**Développé pour connecter les jeunes ruraux aux opportunités agricoles** 🌾

**Version** : 1.0.0  
**Support** : support@burkindiagro.bf

## 📦 Démarrage rapide

```bash
# 1. Backend
cd backend && npm install && npm run dev

# 2. Flutter (dans un autre terminal)
flutter pub get
flutter run -d linux   # ou android, web, etc.
```
