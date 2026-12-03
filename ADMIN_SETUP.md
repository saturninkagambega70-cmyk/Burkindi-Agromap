# Comment devenir Administrateur

## Méthode Simple (Console Firebase)

1. **Créez votre compte** dans l'application avec votre email personnel
2. **Connectez-vous à Firebase Console** : [console.firebase.google.com](https://console.firebase.google.com)
3. Sélectionnez votre projet **agromap-b7edb**
4. Allez dans **Firestore Database**
5. Cherchez la collection **users**
6. Trouvez votre document (votre email sera dans les données)
7. Modifiez le champ **isAdmin** : changez `false` en `true`
8. Sauvegardez

**C'est tout !** Déconnectez-vous et reconnectez-vous dans l'app, vous serez administrateur.

## Alternative : Script direct

Si vous voulez automatiser cela, voici comment faire via Firebase CLI :

```bash
# Installer Firebase CLI si nécessaire
npm install -g firebase-tools

# Se connecter
firebase login

# Créer un script pour promouvoir un utilisateur
# Fichier: promote-admin.js
```

```javascript
const admin = require('firebase-admin');
admin.initializeApp();

const email = 'saturninkagambega70@gmail.com'; // VOTRE EMAIL

admin.firestore().collection('users')
  .where('email', '==', email)
  .get()
  .then(snapshot => {
    snapshot.forEach(doc => {
      doc.ref.update({ isAdmin: true });
      console.log(`${email} est maintenant administrateur !`);
    });
  });
```

Exécuter : `node promote-admin.js`
